#!/usr/bin/env bash
set -euo pipefail
root="$1"
mkdir "$root/freeze-output" "$root/freeze-library"
# Fresh ordinary install library first; prior dependencies behind it.
export R_LIBS_USER="$root/freeze-library:${R_LIBS_USER:-}"
cd "$root/freeze-output"
R --version
test "$(git -C "$root/sources/fhirviews" rev-parse HEAD)" = "364106e780db7719f5d8e84be09b21ceddd60be9"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2], d[1,"Version"]==a[3], !"RemoteSha" %in% colnames(d))' "$root/sources/fhirviews" fhirviews 0.6.0
R CMD build "$root/sources/fhirviews"
python3 "$root/tools/audit_freeze_source.py" "fhirviews_0.6.0.tar.gz" fhirviews 0.6.0 364106e780db7719f5d8e84be09b21ceddd60be9
R CMD INSTALL --library="$root/freeze-library" "fhirviews_0.6.0.tar.gz"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-packageDescription(a[1],lib.loc=a[3]); stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType)); cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' fhirviews 0.6.0 "$root/freeze-library"
test "$(git -C "$root/sources/fhircore" rev-parse HEAD)" = "af19c2e66c9910ada47d05b273dc464cea5b518f"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2], d[1,"Version"]==a[3], !"RemoteSha" %in% colnames(d))' "$root/sources/fhircore" fhircore 0.1.0
R CMD build "$root/sources/fhircore"
python3 "$root/tools/audit_freeze_source.py" "fhircore_0.1.0.tar.gz" fhircore 0.1.0 af19c2e66c9910ada47d05b273dc464cea5b518f
R CMD INSTALL --library="$root/freeze-library" "fhircore_0.1.0.tar.gz"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-packageDescription(a[1],lib.loc=a[3]); stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType)); cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' fhircore 0.1.0 "$root/freeze-library"
test "$(git -C "$root/sources/fhirbuild" rev-parse HEAD)" = "5daf912fe55df48e7f20b7c8cda103540d83495c"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2], d[1,"Version"]==a[3], !"RemoteSha" %in% colnames(d))' "$root/sources/fhirbuild" fhirbuild 0.2.0
R CMD build "$root/sources/fhirbuild"
python3 "$root/tools/audit_freeze_source.py" "fhirbuild_0.2.0.tar.gz" fhirbuild 0.2.0 5daf912fe55df48e7f20b7c8cda103540d83495c
R CMD INSTALL --library="$root/freeze-library" "fhirbuild_0.2.0.tar.gz"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-packageDescription(a[1],lib.loc=a[3]); stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType)); cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' fhirbuild 0.2.0 "$root/freeze-library"
test "$(git -C "$root/sources/fhiretl" rev-parse HEAD)" = "28c54a7c30345c650e18927e180d521fd59e1a1d"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2], d[1,"Version"]==a[3], !"RemoteSha" %in% colnames(d))' "$root/sources/fhiretl" fhiretl 0.2.0
R CMD build "$root/sources/fhiretl"
python3 "$root/tools/audit_freeze_source.py" "fhiretl_0.2.0.tar.gz" fhiretl 0.2.0 28c54a7c30345c650e18927e180d521fd59e1a1d
R CMD INSTALL --library="$root/freeze-library" "fhiretl_0.2.0.tar.gz"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-packageDescription(a[1],lib.loc=a[3]); stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType)); cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' fhiretl 0.2.0 "$root/freeze-library"
test "$(git -C "$root/sources/fhirstack" rev-parse HEAD)" = "f3a2cb3afd8204b61999b916b98fcfbd6674ae20"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-read.dcf(file.path(a[1],"DESCRIPTION")); stopifnot(d[1,"Package"]==a[2], d[1,"Version"]==a[3], !"RemoteSha" %in% colnames(d))' "$root/sources/fhirstack" fhirstack 0.1.0
R CMD build "$root/sources/fhirstack"
python3 "$root/tools/audit_freeze_source.py" "fhirstack_0.1.0.tar.gz" fhirstack 0.1.0 f3a2cb3afd8204b61999b916b98fcfbd6674ae20
R CMD INSTALL --library="$root/freeze-library" "fhirstack_0.1.0.tar.gz"
Rscript --vanilla -e 'a<-commandArgs(TRUE); d<-packageDescription(a[1],lib.loc=a[3]); stopifnot(identical(d$Version,a[2]),is.null(d$RemoteSha),is.null(d$RemoteType)); cat("ORDINARY_INSTALL",a[1],d$Version,"no RemoteSha/RemoteType\n")' fhirstack 0.1.0 "$root/freeze-library"
Rscript --vanilla "$root/tools/five_source_smoke.R"
python3 "$root/tools/audit_freeze_source.py" --verify-all
