# P0.21 WebRTC Static Archive Member Provenance

**Base main:** 0580ef43c0686673dc3e74939e5c14b37ff7a502  
**WebRTC release:** webrtc-a545de4  
**Windows archive:** webrtc-win-x64-release.zip  
**Static library:** lib/webrtc.lib  
**Previous evidence:** P0.20 artifact [15991918368](https://github.com/armanpreet-singh/meowCord/actions/runs/47658910862/artifacts/15991918368)

## 1. Objective

Create a reviewable crosswalk between the object member names recorded by Visual Studio lib.exe /nologo /LIST and object targets/compile commands described by the exact Ninja build graphs shipped in the verified WebRTC archive.

The goal is source-provenance leads for subsequent human review. This does not determine which static-library members were selected by the final application link and does not resolve license obligations.

## 2. Inputs and integrity

The exporter consumes:

- The P0.19 native-webrtc-archive-members.csv file manifest.
- P0.20 webrtc-static-library-info.csv and raw webrtc-static-library-members.txt. The P0.20 exporter validates that the list contains at least one .obj member and records its count.
- The verified archive files webrtc.ninja, desktop_capture.ninja, args.gn and LICENSE.md.

Before querying the graph files, the exporter verifies their byte sizes and SHA-256 values against the P0.19 archive manifest. It also confirms that the P0.20 static-library size and SHA-256 equal the exact lib/webrtc.lib manifest row.

## 3. Crosswalk procedure

The Windows CI job uses the Ninja executable available on the hosted Windows runner to query both archive-contained graph files without building or modifying the native payload:

- ninja -f webrtc.ninja -t targets all
- ninja -f webrtc.ninja -t commands
- ninja -f desktop_capture.ninja -t targets all
- ninja -f desktop_capture.ninja -t commands

It records object-file target paths and compile-command object outputs/source-path candidates. The exporter extracts .obj member names from the validated P0.20 LIB listing and joins them to graph records by case-insensitive object-file leaf name.

The CSV classifies each archive member as:

- MATCHED_COMMAND_SOURCE_CANDIDATE
- MATCHED_WITHOUT_SOURCE_PATH
- AMBIGUOUS_GRAPH_MATCH
- NO_BUILD_GRAPH_MATCH

It also emits graph target and compile-command inventories plus a summary with counts. A name-based join deliberately retains ambiguous and unmatched rows rather than forcing a source assignment.

## 4. Compact review artifact

The workflow separately uploads meowcord-webrtc-provenance-audit, containing the crosswalk, graph outputs, source metadata files, P0.19 manifest, P0.20 static-library listing and metadata, selected notice candidates, and a SHA-256 manifest for the review package. This keeps the review evidence independently retrievable from the larger native payload artifact.

## 5. Evidence boundaries

- Ninja target and command paths are build-graph declarations, not proof that the corresponding object was compiled in this exact build.
- The crosswalk joins by basename. Identical object names in different graph locations can produce ambiguous matches; unmatched names can reflect generated objects, response files, naming conventions or graph scope.
- Command-line source paths are candidate inputs only. Their source bytes are not included or hashed here, and a source path does not identify a license by itself.
- Neither lib.exe /LIST nor this crosswalk proves which archive members survived the final executable link. A linker map or equivalent link trace is a separate evidence requirement.
- No native component is approved for redistribution and no package-level license queue row is closed by P0.21.

## 6. Acceptance

P0.21 CI acceptance requires successful parsing of a non-empty static-member listing and reconciliation with the P0.20 recorded member count, successful Ninja target and command queries for both pinned graphs, a crosswalk row for every parsed archive member, verification of the library and graph input hashes, and upload of the compact evidence artifact.
