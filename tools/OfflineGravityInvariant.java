import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import java.util.HexFormat;
import java.security.MessageDigest;
import org.hl7.fhir.validation.ValidationEngine;
import org.hl7.fhir.utilities.http.ManagedWebAccess;
import org.hl7.fhir.utilities.FhirPublication;
import org.hl7.fhir.model.Base;
import org.hl7.fhir.model.core.Resource;
import org.hl7.fhir.model.core.CodeSystem;
import org.hl7.fhir.model.core.OperationOutcome;
import org.hl7.fhir.model.core.formats.JsonParser;
import org.hl7.fhir.model.utilities.formats.FhirFormat;

/** Public-only structural comparison: base validation and actual FHIRPath
 * evaluation of a single exact published Gravity invariant. The full IG and
 * VSAC dependencies are NOT loaded; this is not profile validation. */
public class OfflineGravityInvariant {
  public static void main(String[] args) throws Exception {
    if(args.length!=8) throw new IllegalArgumentException("fixtures/results/txcache/expression and two public CS files + digests");
    Path fixtures=Path.of(args[0]),out=Path.of(args[1]),txcache=Path.of(args[2]);
    String expr=Files.readString(Path.of(args[3]));
    ManagedWebAccess.setAccessPolicy(ManagedWebAccess.WebAccessPolicy.PROHIBITED);
    ValidationEngine engine=new ValidationEngine.ValidationEngineBuilder()
      .withVersion("4.0.1").withNoTerminologyServer().withTerminologyCachePath(txcache.toString())
      .fromSource("hl7.fhir.r4.core#4.0.1");
    System.out.println("TERMINOLOGY_SETUP "+engine.setTerminologyServer(null,null,FhirPublication.R4,(String)null));
    ManagedWebAccess.setAccessPolicy(ManagedWebAccess.WebAccessPolicy.PROHIBITED);
    // Exactly two public IG-owned category CodeSystem resources; no IG package or terminology server.
    String[] urls={"http://hl7.org/fhir/us/core/CodeSystem/us-core-category","http://hl7.org/fhir/us/sdoh-clinicalcare/CodeSystem/SDOHCC-CodeSystemTemporaryCodes"};
    String[] versions={"7.0.0","3.0.0"};
    for(int i=0;i<2;i++) {
      Path file=Path.of(args[4+2*i]);
      String expectedSha=args[5+2*i];
      byte[] bytes=Files.readAllBytes(file);
      String sha=HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(bytes));
      if(!sha.equals(expectedSha)) throw new IllegalStateException("public category file digest mismatch");
      Resource parsed=engine.getIgLoader().loadResourceByVersion("4.0.1",bytes,file.getFileName().toString());
      if(!(parsed instanceof CodeSystem cs)||!urls[i].equals(cs.getUrl())||!versions[i].equals(cs.getVersion()))
        throw new IllegalStateException("wrong public category identity");
      engine.getContext().cacheResource(cs);
      System.out.println("PUBLIC_CATEGORY_REGISTERED "+cs.getUrl()+"|"+cs.getVersion()+" sha256="+sha);
    }
    engine.prepare();
    Set<String> expected=Set.of("hl7.fhir.r4.core#4.0.1","hl7.fhir.xver-extensions#0.1.0");
    System.out.println("ENGINE_FHIR_VERSION "+engine.getContext().getFHIRVersion());
    System.out.println("ENGINE_PACKAGES "+new TreeSet<>(engine.getContext().getLoadedPackages()));
    if(!"4.0.1".equals(engine.getContext().getFHIRVersion())||!expected.equals(new TreeSet<>(engine.getContext().getLoadedPackages())))
      throw new IllegalStateException("exact base context missing");
    for(int i=0;i<2;i++) {
      CodeSystem cs=engine.getContext().fetchResource(CodeSystem.class,urls[i]+"|"+versions[i]);
      if(cs==null||!versions[i].equals(cs.getVersion())) throw new IllegalStateException("public category resource not resolved exactly");
      System.out.println("PUBLIC_CATEGORY_RESOLVED "+urls[i]+"|"+versions[i]);
    }
    for(String name:List.of("ContainsSdohCategory","MissingSdohCategory")) {
      byte[] bytes=Files.readAllBytes(fixtures.resolve(name+".json"));
      OperationOutcome outcome;
      try(InputStream in=Files.newInputStream(fixtures.resolve(name+".json"))) {
        outcome=engine.validate(FhirFormat.JSON,in,List.of());
      }
      try(OutputStream result=Files.newOutputStream(out.resolve(name+".outcome.json"))) {
        new JsonParser(engine.getContext().getModelContext()).compose(result,outcome);
      }
      Resource resource=engine.getIgLoader().loadResourceByVersion("4.0.1",bytes,name+".json");
      List<Base> result=engine.getFhirPathEngine().evaluate(resource,expr);
      if(result.size()!=1||!"boolean".equals(result.get(0).fhirType())) throw new IllegalStateException("FHIRPath boolean singleton required");
      String val=result.get(0).primitiveValue();
      if(!("true".equals(val)||"false".equals(val))) throw new IllegalStateException("unexpected boolean");
      Files.writeString(out.resolve(name+".invariant.txt"),val);
      System.out.println("INVARIANT_RESULT "+name+" SDOH-Obs-4="+val);
    }
    if(!expected.equals(new TreeSet<>(engine.getContext().getLoadedPackages()))) throw new IllegalStateException("unexpected package load");
  }
}
