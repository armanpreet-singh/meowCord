# P0.19 Native Archive Integrity and Windows Payload Manifest

**Review date:** 2026-12-06  
**Repository baseline:** `778c61a376ae4e5dd7b954fef05f34b087205c69`  
**LiveKit SDK:** `livekit = 0.12.2`  
**WebRTC release:** `webrtc-a545de4`  
**Target asset:** `webrtc-win-x64-release.zip`

## 1. Scope

P0.19 addresses the native archive integrity gap identified in P0.18 for the current Windows x64 Release PoC path. It creates two distinct machine-readable evidence sets:

1. A target-filtered Cargo native build/link signal inventory for `x86_64-pc-windows-msvc`.
2. A file-level manifest for the exact prebuilt WebRTC archive consumed by the LiveKit Windows build.

The archive manifest is not a substitute for a license/notice compatibility decision or a full runtime SBOM.

## 2. Pinned WebRTC archive

| Field | Pinned value |
|---|---|
| Release tag | `webrtc-a545de4` |
| Asset | `webrtc-win-x64-release.zip` |
| Target directory | `win-x64-release` |
| Download URL | https://github.com/livekit/rust-sdks/releases/download/webrtc-a545de4/webrtc-win-x64-release.zip |
| Expected size | 114,348,165 bytes |
| Expected SHA-256 | `862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146` |

These pinned values are taken from the versioned LiveKit `webrtc-sys` build helper and the GitHub release asset metadata documented in P0.18. The helper reads `LK_CUSTOM_WEBRTC` before falling back to its own download/cache path. If the configured directory already exists, the helper does not invoke its own download routine.

## 3. Verification and build consumption

`scripts/windows/Initialize-VerifiedWebRtcArchive.ps1` downloads the pinned asset into the workflow artifact workspace. It checks the exact byte length and SHA-256 before opening the ZIP. A mismatch terminates the step without extraction.

After the digest check, the extractor rejects rooted or traversal paths, unexpected top-level roots, duplicate file paths and symbolic-link entries. It verifies the expected target directory, `webrtc.ninja`, `desktop_capture.ninja`, `args.gn`, `LICENSE.md`, the `include/` tree and `lib/webrtc.lib` are present.

The script exports `native-webrtc-archive-members.csv`. Every regular file row records the original archive member path, target-relative path, compressed and uncompressed lengths, release/asset identity, whole-archive SHA-256 and extracted member SHA-256. It sets `LK_CUSTOM_WEBRTC` in `GITHUB_ENV`, directing later Cargo invocations in the same workflow job to the verified directory. This avoids inspecting one archive while Cargo independently downloads and consumes another.

After the Debug-profile Cargo checks/tests and Release link, the LiveKit workflow rechecks the archive digest and every extracted member hash, then uploads the archive, extracted tree, summary, manifest and PE import evidence together.

## 4. Target-filtered Cargo graph

The dependency inventory retains the existing conservative all-features/all-target output:

- `native-build-footprint.csv`: broad all-target resolution and native metadata signals.
- `windows-x64-msvc-native-build-footprint.csv`: native metadata signal rows whose package IDs are present in the `x86_64-pc-windows-msvc` all-features resolved graph.

The second file is generated with:

```powershell
cargo metadata --manifest-path <PoC Cargo.toml> --all-features --filter-platform x86_64-pc-windows-msvc --format-version 1 --locked
```

It records project, target triple, feature selection, package identity/source, Cargo `links`, custom-build targets, native crate types, package target summaries, resolved features and signal classifications. CI checks that rows have the requested target triple, valid native signals and unique package identities.

Cargo's `--filter-platform` filters the resolved dependency graph. The `packages` array remains package-manifest metadata, and target summaries can mention targets not compiled for the selected target. The CSV is therefore not a compiled-object list, linked-library map or final payload SBOM. See the [Cargo metadata reference](https://doc.rust-lang.org/cargo/commands/cargo-metadata.html).

## 5. Native and legal review boundaries

The archive-level manifest provides exact file paths, byte sizes and SHA-256 hashes for the static WebRTC payload and included material. It improves reproducibility and gives the P0.14 license review a concrete archive evidence source.

The following remain open:

- Confirm that the exact archive's `LICENSE.md` and included notices fully identify every third-party component and required attribution.
- Map archive file/component provenance to the package or upstream component and license obligations.
- Review the archive's static-library contents and the relationship between object members and linked application code.
- Keep statically linked code, Windows import libraries, direct PE DLL imports, runtime-loaded modules, system APIs and audio device/driver requirements as separate evidence classes.
- Perform physical Windows audio/device tests; CI success does not demonstrate audible two-client calls or resource cleanup.
- Complete the project-wide license choice and dependency compatibility review before distribution.

No Cargo manifest, Cargo.lock, LiveKit SDK version, Slint renderer selection, application source or Windows DLL import baseline is changed by this task.

**P0.19 result:** complete for the pinned Windows x64 archive integrity and target-filtered Cargo metadata scope. PR #30 merged as `ea17300512ca9b01c2ff1902773691a9d252a188`. PR-head LiveKit run [47655892298](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298), dependency inventory run [47655892289](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892289), and post-merge LiveKit run [47657133345](https://github.com/armanpreet-singh/meowCord/actions/runs/47657133345) all passed. The post-build integrity step confirmed all 38,755 extracted file members still matched the recorded SHA-256 values. The target-filtered inventory contained 92 native metadata signal rows. The uploaded native payload artifact is [15991255211](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298/artifacts/15991255211) (223,920,931 bytes; SHA-256 `eaf066469e3485ded6dbfce76d62c27203435b2c77c7f0aaab3f8b5091b78975`).

P0.19 does not close the legal or complete native dependency review. P0.20 now follows to index archive notice candidates and record the static library member listing. Physical device/audio acceptance, full third-party component mapping, project-wide license choice and runtime dependency closure remain open.