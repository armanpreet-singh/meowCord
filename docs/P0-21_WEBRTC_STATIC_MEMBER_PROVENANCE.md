# P0.21 WebRTC Static Archive Member Provenance

**Base main:** 0580ef43c0686673dc3e74939e5c14b37ff7a502  
**WebRTC release:** webrtc-a545de4  
**Windows archive:** webrtc-win-x64-release.zip  
**Static library:** lib/webrtc.lib  
**Prior P0.20 evidence:** [PR #32 LiveKit workflow run 47666233901](https://github.com/armanpreet-singh/meowCord/actions/runs/47666233901)

## 1. Objective

Create a reviewable crosswalk between the COFF archive member names recorded by Visual Studio `lib.exe /nologo /LIST` and the explicit object/source paths declared in the exact Ninja graph fragments shipped in the verified WebRTC archive.

The goal is to preserve provenance leads for subsequent human review. This does not determine which static-library members were selected by the final application link and does not resolve license obligations.

## 2. Inputs and integrity

The exporter consumes:

- The P0.19 `native-webrtc-archive-members.csv` file manifest.
- P0.20 `webrtc-static-library-info.csv` and raw `webrtc-static-library-members.txt`. The P0.20 exporter validates that the list contains at least one `.obj` member and records its count.
- The verified archive files `webrtc.ninja`, `desktop_capture.ninja`, `args.gn` and `LICENSE.md`.

Before parsing graph edges, the exporter verifies their byte sizes and SHA-256 values against the P0.19 archive manifest. It also confirms that the P0.20 static-library size and SHA-256 equal the exact `lib/webrtc.lib` manifest row, and that the recorded archive-member count matches the parsed listing.

## 3. Crosswalk procedure

The archive files are not self-contained Ninja build files. They are exported graph fragments: both contain build edges but omit `rule` declarations, including the `alink` rule. Running `ninja -f webrtc.ninja -t targets all` therefore fails before Ninja can answer the query. The exporter does not add guessed rule definitions or try to execute the build.

Instead, the PowerShell exporter parses the verified explicit `build` edge records:

1. It locates the single `obj/webrtc.lib` edge in `webrtc.ninja` and extracts its explicit `.obj` inputs.
2. It reconciles each `lib.exe /LIST` member path against those object input paths using normalized full relative paths, rather than relying on basename-only matching.
3. It parses `.obj` output edges from `desktop_capture.ninja` and records source files only when a supported source extension appears as an explicit input on the same edge.
4. It retains exact path matches, basename-only leads, ambiguous names and missing source-edge rows as distinct statuses.
5. It exports the raw graph files, the archive-member manifest/listing, object-input inventory, source-edge inventory, crosswalk and SHA-256 index in a compact review artifact.

The PR #32 exact-head LiveKit run [47666233901](https://github.com/armanpreet-singh/meowCord/actions/runs/47666233901) verified the corrected P0.20 `lib.exe /LIST` evidence: 3,156 object member names were parsed and the P0.20 member-count reconciliation passed. That run then exposed the standalone-Ninja query defect described above; the edge parser in the follow-up revision is intended to replace that failing query.

## 4. Compact review artifact

The workflow separately uploads `meowcord-webrtc-provenance-audit`, containing the crosswalk, graph outputs/raw metadata, P0.19 manifest, P0.20 static-library listing and metadata, selected notice candidates, and a SHA-256 manifest for the review package. This keeps the review evidence independently retrievable from the larger native payload artifact.

## 5. Evidence boundaries

- The `obj/webrtc.lib` edge exposes 3,156 explicit object input paths, which are reconciled to the 3,156 names from the static archive listing. This demonstrates path agreement between those two records, not that each object was compiled during the exact application build.
- `desktop_capture.ninja` contains per-object build edges. A source path appearing as an explicit input is a candidate reference, not proof that the file is the complete source closure or was compiled in the current build.
- The parser does not expand Ninja variables, rules, response files or implicit dependencies. It does not invoke a compiler, link editor or Ninja build.
- The crosswalk is not linker-map evidence. Neither `lib.exe /LIST` nor a Ninja build edge proves which archive members survived the final executable link. A linker map or equivalent link trace is a separate requirement.
- Source files are not fetched or hashed here, so exact upstream source revision and applicable file-level license terms are not established.
- No native component is approved for redistribution and no package-level license queue row is closed by P0.21.

## 6. Acceptance

P0.21 CI acceptance requires successful parsing of the non-empty static-member listing, reconciliation with P0.20's recorded member count, an exact object-input path match for every listed member in the `obj/webrtc.lib` edge, successful parsing of both verified graph fragments, a crosswalk row for every archive member, integrity verification of the library and graph inputs, and upload of the compact evidence artifact. The exported counts must distinguish explicit source-edge candidates from unmatched or basename-only leads.
