# P0.20 WebRTC Native Notice and Static Library Evidence

**Base main:** `ea17300512ca9b01c2ff1902773691a9d252a188`  
**Previous evidence:** P0.19 native payload artifact [15991255211](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298/artifacts/15991255211)  
**WebRTC release:** `webrtc-a545de4`  
**Windows archive:** `webrtc-win-x64-release.zip`

## 1. Objective

Turn the verified P0.19 archive extraction into a reviewable native notice evidence set and capture the member listing of the statically linked Windows WebRTC library. This is evidence collection, not a license compatibility decision.

## 2. Notice candidate collection

`scripts/windows/Export-WebRtcNativeArchiveEvidence.ps1` reads the P0.19 `native-webrtc-archive-members.csv` and the corresponding verified extraction. It selects text-like files with legal/attribution-related names (license, licence, copying, copyright, notice, patent, authors, contributors, third-party and acknowledgements). It also captures README files under explicit third-party, license or notice directories as supporting leads.

Before a candidate is copied, the script verifies its current file size and SHA-256 against the P0.19 member record. Candidate copies preserve the archive-relative directory tree. `native-webrtc-notice-candidates.csv` records release/asset identity, archive member path, target-relative path, candidate class, size and SHA-256.

Filename and directory matching is intentionally conservative evidence discovery. It can miss notice text embedded in source files, generated files or native binaries, and it may capture files that ultimately do not contain applicable legal terms. Every candidate requires human source and scope review.

## 3. Static library member evidence

The script verifies `lib/webrtc.lib` against its P0.19 manifest row, records the exact byte length and SHA-256 in `webrtc-static-library-info.csv`, then runs Visual Studio `dumpbin /nologo /LIST` and saves the raw output in `webrtc-static-library-members.txt`.

The listing records archive member names in the COFF static library. It does not prove which object members survive the final application link, identify the exact upstream package for each object, establish source provenance, or resolve each object to a license/notice. Follow-on review may need linker map data and version-matched upstream GN/build metadata.

## 4. CI and artifact

The LiveKit Windows workflow syntax-checks the script, runs it against `LK_CUSTOM_WEBRTC` after the P0.19 archive/member post-build integrity check, and uploads its evidence directory together with the existing native payload artifact.

Expected evidence outputs:

- `native-webrtc-notice-candidates.csv`
- `notice-candidates/` path-preserved copies
- `webrtc-static-library-info.csv`
- `webrtc-static-library-members.txt`
- `native-webrtc-notice-and-library-summary.md`

## 5. Acceptance and limits

P0.20 CI acceptance requires a non-empty candidate list, successful per-candidate hash reconciliation, an exact `webrtc.lib` manifest match, successful `dumpbin /LIST`, and upload of the evidence artifact.

Passing these checks does not prove notice completeness, third-party component coverage, binary redistribution compatibility or a final SBOM. Continue to keep static library object members, selected linker inputs, direct PE imports, transitive/runtime-loaded modules and device/driver dependencies as separate evidence classes. Project-wide licensing and physical Windows audio acceptance remain unresolved.