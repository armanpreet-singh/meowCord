# P0.22 WebRTC Linker-Map Evidence

**Base main:** e952a4a2af40e66fa96970fa8edcb1872847cec4  
**P0.21 evidence artifact:** [15996936339](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641/artifacts/15996936339)  
**Static library:** lib/webrtc.lib from WebRTC release webrtc-a545de4  
**Executable:** meowcord-livekit-windows-poc.exe  
**Target:** x86_64-pc-windows-msvc

## 1. Objective

Capture the final LiveKit Windows executable's MSVC linker map. Correlate MSVC Lib:Object rows labeled libwebrtc_sys-<crate-hash>:object.obj with the verified P0.20 native webrtc.lib member listing.

P0.21 established that all 3,156 P0.20 archive member paths reconcile with the explicit obj/webrtc.lib input edge in the verified webrtc.ninja fragment. P0.22 adds a separate link-stage evidence class: which object members have symbol rows attributed to the native WebRTC sys archive in the final executable's map.

## 2. Capture method

After the normal Release build, CI invokes cargo rustc for the LiveKit PoC's final binary with one MSVC linker argument:

- /MAP:<path> to emit a map file.

An earlier attempt to capture /VERBOSE:LIB through Cargo/rustc's process output produced only Cargo status lines, not LINK's verbose diagnostics. The final workflow does not pass /VERBOSE:LIB and does not claim that the Cargo/rustc capture file is a raw linker verbose trace.

Rustc's -C link-arg forwards an individual argument to the linker. The capture is applied only to the final package binary invocation; it does not modify the repository's shared Rust flags, Cargo manifests, lockfiles or dependency versions.

References:

- Microsoft LINK output files: https://learn.microsoft.com/en-us/cpp/build/reference/link-output?view=msvc-170
- Rustc codegen option link-arg: https://doc.rust-lang.org/rustc/codegen-options/#link-arg

## 3. Evidence exporter

scripts/windows/Export-WebRtcLinkerMapEvidence.ps1:

1. Requires the map, Cargo/rustc build-capture output, P0.20 member listing/metadata and exact release executable.
2. Reconciles the parsed .obj listing count against P0.20's recorded member count.
3. Parses map symbol rows whose Lib:Object field is labeled libwebrtc_sys-<16-hex-character-crate-hash>:object.obj, the actual form emitted by LINK.
4. Matches object paths to archive members by exact normalized relative path first, then by unique basename.
5. Retains duplicate-basename and unknown-object references as unresolved evidence rather than forcing a match.
6. Exports per-symbol references, per-archive-member statuses, unresolved references, binary/map hashes, the raw map, libwebrtc_sys map rows, Cargo/rustc capture output and a review-package SHA-256 index.
7. Treats zero parsed libwebrtc_sys map rows as an explicit no-observation result. The raw map is retained for review; absence of a map row does not prove that no archive member was extracted or processed.

The fixture smoke test covers the actual libwebrtc_sys map label, exact path matches, unique-basename fallback, ambiguous duplicate basenames, ignored references from unrelated libraries, zero-row export behavior and package-index generation.

## 4. P0.22 result

Exact-head LiveKit Windows run [47676768405](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405) passed every step, including Release link, linker-map capture, the exporter and compact artifact upload. The compact artifact [15999860894](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405/artifacts/15999860894) contains 24 package files; all 24 SHA-256 entries were independently verified.

The artifact records executable SHA-256 `3983a0c8fdbd0a5dfc24fc91130660c27742b665e9507fa2b4b3227945a02275`, map SHA-256 `66b6edf80c42adeae7d53c1d02655f2e4bf31bb191c8f7677a22db4ba8a21521`, and static `webrtc.lib` SHA-256 `3e5959b5320579814706848a0641224db22f03a374493e90cbd235948977f930`.

- 3,156 archive-member records were compared with the final executable's map.
- 52,441 WebRTC sys map symbol rows were parsed.
- 47,506 symbol rows were assigned to an archive member by unique basename.
- 4,935 symbol rows remained ambiguous because duplicate basenames exist in the archive.
- The per-member table contains 1,883 unique-basename attributed member rows, 249 ambiguous member rows and 1,024 members without a map symbol row.
- Zero map object references were absent from the P0.20 archive inventory.
- The map exposes object basenames, not archive-relative paths; no exact-path member matches were claimed.

The Cargo/rustc capture contains build status output only. It is retained as build provenance and is not an MSVC /VERBOSE:LIB trace.

## 5. Evidence boundary

A map row attributed to libwebrtc_sys-<crate-hash>:object.obj is positive evidence that the linked image's map-exposed public/static symbol table attributes a symbol to an object from the native WebRTC sys archive. Matching against P0.20's webrtc.lib listing uses object basenames; unique names are assigned to one archive member and duplicate names remain ambiguous.

A member absent from those symbol tables is not proof that the linker did not extract or process the object. A map file is not a complete object-extraction trace and should not be treated as a complete list of selected static-library members. The captured Cargo/rustc console output is retained for build provenance only. It is not represented as raw /VERBOSE:LIB output because LINK diagnostics were not forwarded into that stream in CI.

This evidence does not prove exact upstream source revision, source-file hashes, complete source closure, license scope, notice completeness or redistribution approval. The link-map record remains separate from the P0.21 Ninja build-edge candidates and the P0.10 direct PE import inventory.

## 6. Acceptance

P0.22 CI acceptance requires:

- Successful Release executable link with an MSVC /MAP file generated.
- Exact binary, map, static library metadata and archive member inputs recorded with SHA-256 hashes.
- Successful archive-member reconciliation when map rows are present, or an explicit zero-observation report with raw map/log evidence retained when no WebRTC attribution rows are exposed.
- Explicit retention of ambiguous/unmatched references.
- Passing fixture tests for the libwebrtc_sys label, exact paths, unique basenames, ambiguous matches and zero-row export behavior.
- Compact review artifact upload.
