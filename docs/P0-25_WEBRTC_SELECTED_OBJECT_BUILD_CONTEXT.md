# P0.25 Selected WebRTC Object Build Context

**Base main:** aaa6d3c4fdd36b49ebe0f80b6e18be6ba2eb26e7
**P0.24 source evidence:** [artifact 16005611505](https://github.com/armanpreet-singh/meowCord/actions/runs/47690936619/artifacts/16005611505)
**Upstream revision:** [a545de45259b47dfac5f3635863e47cb601f1bb2](https://github.com/livekit/libwebrtc/commit/a545de45259b47dfac5f3635863e47cb601f1bb2)

## 1. Objective

Capture the target-level build context for the five WebRTC desktop-capture objects that P0.23 joined to explicit source edges and unique final-link map attribution, then P0.24 tied to immutable upstream source-file identities. Preserve the build declarations surrounding those object edges without overstating what the archived Ninja fragments reveal.

## 2. Inputs and joins

The Windows exporter reads the pinned archive's `args.gn`, `desktop_capture.ninja` and `webrtc.ninja`, together with the P0.21 static-member crosswalk, corrected P0.23 linker/source crosswalk and P0.24 selected source evidence.

For each selected object it requires:
- One P0.21 exact archive-member path.
- One P0.23 exact source-path candidate.
- One P0.24 selected source-file record with matching source path and immutable Git blob identity.
- One `cxx` build edge with exactly one direct source input.
- Both declared `desktop_capture.inputs` and `desktop_capture.inputdeps` implicit dependency groups.
- Exactly one occurrence in the `desktop_capture.lib` build edge and one occurrence in the `webrtc.lib` build edge.

The selected objects are:
- `cropping_window_capturer_win.obj`
- `dxgi_duplicator_controller.obj`
- `full_screen_win_application_handler.obj`
- `dxgi_desktop_frame.obj`
- `wgc_capture_session.obj`

## 3. Evidence outputs

The exporter adds four CSV records and one summary file to the compact P0.23 review package:

- `webrtc-selected-object-build-context.csv`: five source/object rows, direct cxx input, source-file variables, implicit dependency-group references, P0.24 hashes, P0.21 member index and archive-edge occurrence counts.
- `webrtc-selected-build-settings.csv`: raw GN arguments and target-level `defines`, `include_dirs`, `cflags`, `cflags_cc` and target label/output settings, each with source file, line number and SHA-256.
- `webrtc-selected-target-dependencies.csv`: object-edge implicit inputs plus shared target-level phony group inputs and generated dependency references. Association scope is explicit.
- `webrtc-selected-object-archive-membership.csv`: direct membership counts for the `desktop_capture.lib` and `webrtc.lib` Ninja archive edges.
- `webrtc-selected-object-build-context-summary.md`: source hashes, Ninja fragment hashes, settings fingerprint, row counts and interpretation boundaries.

The compact package SHA-256 manifest is regenerated after these files are copied into the review package.

## 4. Interpretation

The captured `desktop_capture.ninja` fragment declares the five source/object edges and one shared target-level settings block. Each selected object edge uses the `cxx` rule and references the same two implicit target dependency groups. The `webrtc.ninja` static archive edge names each selected object path directly. This adds target build context to P0.21/P0.23/P0.24 without changing their evidence classifications.

The target-wide `desktop_capture.inputdeps` group includes generated dependency targets. These records are shared prerequisites for the target, not per-file header includes. They are not expanded into claims that every generated target was produced or consumed by a specific object.

## 5. Evidence boundaries

- The archived files contain `args.gn`, `desktop_capture.ninja` and `webrtc.ninja`, but not the root `build.ninja` or toolchain rule definition. The `cxx` rule command template is therefore unavailable, and this task does not reconstruct exact compiler invocations.
- The selected object edges do not provide per-file compiler depfiles or expanded header include lists. Target-wide phony dependencies are recorded separately from object-edge inputs.
- Ninja build declarations are graph evidence. They do not prove that source bytes were compiled into the archive object, that generated prerequisites were produced in the packaged build, or that this application re-ran the upstream WebRTC build.
- P0.24 source hashes establish upstream file identity, while P0.22 linker-map rows establish symbol attribution to archive members. P0.25 joins those records to declared Ninja graph context; it does not collapse their separate evidence boundaries.
- Full WebRTC source closure, third-party dependency closure, notice completeness, license compatibility and redistribution approval remain open.

## 6. Acceptance

P0.25 CI acceptance requires five unique selected object rows, exact direct-source path matches to P0.24, one `cxx` edge per object, both shared target dependency groups, reconciliation of seven map-symbol rows, unique membership in both archive edges, captured GN/target settings, a negative missing-edge fixture and a refreshed compact artifact manifest with file sizes and SHA-256 values verified.
