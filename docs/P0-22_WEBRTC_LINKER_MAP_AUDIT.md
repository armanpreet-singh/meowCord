# P0.22 WebRTC Linker-Map Evidence

**Base main:** e952a4a2af40e66fa96970fa8edcb1872847cec4  
**P0.21 evidence artifact:** [15996936339](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641/artifacts/15996936339)  
**Static library:** lib/webrtc.lib from WebRTC release webrtc-a545de4  
**Executable:** meowcord-livekit-windows-poc.exe  
**Target:** x86_64-pc-windows-msvc

## 1. Objective

Capture the final LiveKit Windows executable's MSVC linker map and verbose library-resolution output. Correlate webrtc.lib:object.obj references in the map's symbol tables with the verified P0.20 static-library member listing.

P0.21 established that all 3,156 P0.20 archive member paths reconcile with the explicit obj/webrtc.lib input edge in the verified webrtc.ninja fragment. P0.22 adds a separate link-stage evidence class: which object members have symbol rows attributed to webrtc.lib in the final executable's map.

## 2. Capture method

After the normal Release build, CI invokes cargo rustc for the LiveKit PoC's final binary with two MSVC linker arguments:

- /MAP:<path> to emit a map file.
- /VERBOSE:LIB to retain library search and load diagnostics.

Rustc's -C link-arg forwards an individual argument to the linker. The capture is applied only to the final package binary invocation; it does not modify the repository's shared Rust flags, Cargo manifests, lockfiles or dependency versions.

References:

- Microsoft LINK output files: https://learn.microsoft.com/en-us/cpp/build/reference/link-output?view=msvc-170
- Microsoft LINK verbose progress messages: https://learn.microsoft.com/en-us/cpp/build/reference/verbose-print-progress-messages?view=msvc-170
- Rustc codegen option link-arg: https://doc.rust-lang.org/rustc/codegen-options/#link-arg

## 3. Evidence exporter

scripts/windows/Export-WebRtcLinkerMapEvidence.ps1:

1. Requires the map, verbose log, P0.20 member listing/metadata and exact release executable.
2. Reconciles the parsed .obj listing count against P0.20's recorded member count.
3. Parses map symbol rows whose Lib:Object field references webrtc.lib:*.obj.
4. Matches object paths to archive members by exact normalized relative path first, then by unique basename.
5. Retains duplicate-basename and unknown-object references as unresolved evidence rather than forcing a match.
6. Exports per-symbol references, per-archive-member statuses, unresolved references, binary/map hashes and a review-package SHA-256 index.

The fixture smoke test covers exact path matches, unique-basename fallback, ambiguous duplicate basenames, ignored references from unrelated libraries and package-index generation.

## 4. Evidence boundary

A map row attributed to webrtc.lib:object.obj is positive evidence that the linked image's map-exposed public/static symbol table attributes a symbol to that archive member.

A member absent from those symbol tables is not proof that the linker did not extract or process the object. A map file is not a complete object-extraction trace and should not be treated as a complete list of selected static-library members. The raw /VERBOSE:LIB output is retained as corroborating evidence, but the parser does not infer more than the tool output states.

This evidence does not prove exact upstream source revision, source-file hashes, complete source closure, license scope, notice completeness or redistribution approval. The link-map record remains separate from the P0.21 Ninja build-edge candidates and the P0.10 direct PE import inventory.

## 5. Acceptance

P0.22 CI acceptance requires:

- Successful Release executable link with an MSVC /MAP file generated.
- Non-empty /VERBOSE:LIB log capture.
- Exact binary, map, static library metadata and archive member inputs recorded with SHA-256 hashes.
- At least one parsed webrtc.lib:*.obj symbol reference.
- Successful archive-member reconciliation or explicit retention of ambiguous/unmatched references.
- Passing fixture tests for exact, unique-basename and ambiguous matches.
- Compact review artifact upload.
