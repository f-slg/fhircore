import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import org.hl7.fhir.validation.ValidationEngine;
import org.hl7.fhir.utilities.http.ManagedWebAccess;
import org.hl7.fhir.utilities.FhirPublication;
import org.hl7.fhir.model.core.OperationOutcome;
import org.hl7.fhir.model.core.StructureDefinition;
import org.hl7.fhir.model.core.formats.JsonParser;
import org.hl7.fhir.model.utilities.formats.FhirFormat;

/**
 * Independent synthetic QA of the official pinned ValidationEngine API.
 * Uses exact versioned packages, never the CLI's unversioned IG resolver.
 * No custom validation logic, terminology mocks, or engine modifications.
 */
public class OfflineR6SnapshotValidator {
  public static void main(String[] args) throws Exception {
    if (args.length != 3) throw new IllegalArgumentException("fixture, outcome, tx cache directories required");
    Path fixtures = Path.of(args[0]);
    Path results = Path.of(args[1]);
    Path txcache = Path.of(args[2]);
    // Official host API plus OS network isolation enforced by the launcher.
    ManagedWebAccess.setAccessPolicy(ManagedWebAccess.WebAccessPolicy.PROHIBITED);
    ValidationEngine engine = new ValidationEngine.ValidationEngineBuilder()
      .withVersion("6.0.0-snapshot1")
      .withNoTerminologyServer()
      .withTerminologyCachePath(txcache.toString())
      .fromSource("hl7.fhir.r6.core#6.0.0-snapshot1");
    String tx = engine.setTerminologyServer(null,null,FhirPublication.R6,(String)null);
    System.out.println("TERMINOLOGY_SETUP " + tx);
    ManagedWebAccess.setAccessPolicy(ManagedWebAccess.WebAccessPolicy.PROHIBITED);
    // Same official preparation as validation service; no unversioned IG
    // resolver stage. All actual base validation uses the official engine.
    engine.prepare();
    Set<String> expected = Set.of("hl7.fhir.r6.core#6.0.0-snapshot1","hl7.fhir.xver-extensions#0.1.0");
    Set<String> loaded = new TreeSet<>(engine.getContext().getLoadedPackages());
    System.out.println("ENGINE_FHIR_VERSION " + engine.getContext().getFHIRVersion());
    System.out.println("ENGINE_PACKAGES " + loaded);
    StructureDefinition sd = engine.getContext().fetchResource(StructureDefinition.class,"http://hl7.org/fhir/StructureDefinition/Observation");
    System.out.println("STRUCTURE_DEFINITION_VERSION " + sd.getVersion());
    if (!"6.0.0-snapshot1".equals(sd.getVersion()) || !"6.0.0-snapshot1".equals(engine.getContext().getFHIRVersion()) || !loaded.equals(expected))
      throw new IllegalStateException("exact R6 snapshot versioned package set was not established");
    String[] names;
    try (var stream = Files.list(fixtures)) {
      names = stream.map(p -> p.getFileName().toString()).sorted().map(n -> {
        if (!n.matches("[A-Z][A-Za-z0-9]{1,63}\\.json")) throw new IllegalArgumentException("unexpected fixture path");
        return n.substring(0,n.length()-5);
      }).toArray(String[]::new);
    }
    if (names.length != 4) throw new IllegalStateException("exact 2 fixtures and 2 controls required");
    for (String name : names) {
      OperationOutcome outcome;
      try (InputStream stream = Files.newInputStream(fixtures.resolve(name + ".json"))) {
        outcome = engine.validate(FhirFormat.JSON, stream, List.of());
      }
      try (OutputStream out = Files.newOutputStream(results.resolve(name + ".outcome.json"))) {
        new JsonParser(engine.getContext().getModelContext()).compose(out, outcome);
      }
      System.out.println("OUTCOME " + name);
    }
    Set<String> after = new TreeSet<>(engine.getContext().getLoadedPackages());
    if (!after.equals(expected)) throw new IllegalStateException("unexpected package resolution during validation");
  }
}
