# P0.24 Selected WebRTC Source-File Evidence

**Base main:** 8d1b3d59b07f0f35facddfb615518f517b72ade4
**P0.19 verified Windows archive:** [archive evidence](https://github.com/armanpreet-singh/meowCord/blob/main/docs/P0-19_NATIVE_ARCHIVE_INTEGRITY.md)
**P0.23 corrected review artifact:** [artifact 16001587030](https://github.com/armanpreet-singh/meowCord/actions/runs/47681607573/artifacts/16001587030)

## 1. Objective

Capture immutable source identity, file size, SHA-256 and Git blob identity for the five WebRTC desktop-capture source paths that P0.23 joined to both an exact Ninja source edge and unique final-link map attribution. Capture the upstream root `LICENSE`, `PATENTS` and `AUTHORS` references by the same immutable source revision.

The task is bounded to those five selected source paths. It is not a complete source bill of materials or a license compatibility decision.

## 2. Source revision resolution

The LiveKit Rust SDK release tag `webrtc-a545de4` resolves its source checkout through the pinned `.gclient` reference to `https://github.com/webrtc-sdk/webrtc.git@m150_release`. That repository now resolves to the canonical `livekit/libwebrtc` repository. The `m150_release` branch tip immediately before the Windows release asset publication resolves to immutable commit:

- Repository: [livekit/libwebrtc](https://github.com/livekit/libwebrtc)
- Branch reference: `m150_release`
- Commit: [a545de45259b47dfac5f3635863e47cb601f1bb2](https://github.com/livekit/libwebrtc/commit/a545de45259b47dfac5f3635863e47cb601f1bb2)
- Commit timestamp: 2026-10-22 13:38:38 UTC
- Release tag: `webrtc-a545de4`, whose suffix matches the commit's first seven characters.
- Windows asset: `webrtc-win-x64-release.zip`, 114,348,165 bytes, SHA-256 `862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146`.

The release asset's published size and digest match the pin already enforced by the P0.19 Windows archive initializer. The commit/ref correlation narrows source provenance to an immutable tree; it does not claim to reproduce LiveKit's upstream build.

## 3. Selected source paths

P0.23's corrected crosswalk has five exact source-edge candidates with unique map attribution, covering seven map symbol rows. The source capture script requires this exact set:

| Source path | Archive member | Map symbol rows |
|---|---|---:|
| `modules/desktop_capture/cropping_window_capturer_win.cc` | `cropping_window_capturer_win.obj` | 1 |
| `modules/desktop_capture/win/dxgi_duplicator_controller.cc` | `dxgi_duplicator_controller.obj` | 1 |
| `modules/desktop_capture/win/full_screen_win_application_handler.cc` | `full_screen_win_application_handler.obj` | 1 |
| `modules/desktop_capture/win/dxgi_desktop_frame.cc` | `dxgi_desktop_frame.obj` | 3 |
| `modules/desktop_capture/win/wgc_capture_session.cc` | `wgc_capture_session.obj` | 1 |

For every selected source file, Windows CI downloads the raw content using the immutable commit URL, calculates SHA-256 over the downloaded bytes, calculates the Git blob object ID and requires it to equal the upstream GitHub blob ID recorded during source inspection. The exporter also reconciles each selected member's map symbol count against the per-symbol P0.23 table.

The CSV output records source URL, commit, branch, release tag, source byte size, SHA-256, Git blob SHA-1, copyright year and concise header classification. The raw source bytes are not copied into the artifact.

## 4. License and attribution references

All five inspected source headers identify the WebRTC project authors, refer to a BSD-style license in the root `LICENSE`, and point to `PATENTS` and `AUTHORS`. The evidence script fetches and hashes those three root references at the same immutable commit. It validates that:

- `LICENSE` contains the BSD-style three-condition redistribution text.
- `PATENTS` contains the additional patent-rights grant reference.
- `AUTHORS` is the upstream authors/attribution index.

This identifies the source-level references used by the five files. It does not prove that the separate prebuilt archive's notice set is complete, enumerate third-party subcomponent obligations or select a distribution licensing route.

## 5. Evidence files and workflow

The LiveKit Windows workflow runs:

- `scripts/windows/Export-WebRtcSelectedSourceEvidence.ps1`
- `scripts/windows/Test-WebRtcSelectedSourceEvidence.ps1`

The exporter adds `webrtc-selected-source-file-evidence.csv` and `webrtc-selected-source-file-evidence-summary.md` to the compact P0.23 review package, then regenerates its SHA-256 manifest. The artifact contains hashes and provenance metadata only, not the upstream source files themselves.

## 6. Evidence boundaries

- An exact Ninja edge plus a uniquely attributed map symbol is stronger provenance evidence than either record alone, but it is not proof that the exact upstream file bytes were compiled into the linked archive member.
- A source revision lookup and Git blob match establish the identity of the fetched source file at a pinned upstream commit. They do not reproduce the archive build or enumerate generated inputs, patches applied during packaging or all compiler dependencies.
- Only five selected paths and three root legal/attribution references are inspected here. Full WebRTC source closure, third-party component mapping and notice completeness remain open.
- No legal route, license compatibility conclusion or redistribution approval is made by P0.24.

## 7. Acceptance

P0.24 CI acceptance requires five selected source files, seven symbol rows reconciled to their members, exact Git blob SHA-1 matches against the immutable upstream commit, SHA-256 hashes for all five source files and three root references, valid source header/license-reference classifications, traversal rejection and an updated compact artifact manifest whose file hashes and sizes reconcile.


## 8. Verified implementation result

PR [#36](https://github.com/armanpreet-singh/meowCord/pull/36) merged as `aaa6d3c4fdd36b49ebe0f80b6e18be6ba2eb26e7`. Exact-head LiveKit Windows run [47690936619](https://github.com/armanpreet-singh/meowCord/actions/runs/47690936619) passed all 26 workflow steps, including real upstream source retrieval and evidence export. Compact artifact [16005611505](https://github.com/armanpreet-singh/meowCord/actions/runs/47690936619/artifacts/16005611505) contains eight records, five selected source files and three root references. All five source Git blob SHA-1 values matched the immutable commit, and all 30 manifest file sizes and SHA-256 values were independently verified. The records contain file byte sizes and SHA-256 values; the raw upstream source files were not included.
