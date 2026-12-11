# P0.72 drm-fourcc 2.2.0 archive and upstream source evidence

**Status:** Implementation and exact-head validation are complete on `audit/p0-72-drm-fourcc-2-2-0-evidence-mainline-rebased`, based directly on P0.71 merge `73cbdb5f440d5032377983f5b34f1d98443839dc`. Dependency License Inventory [48774573894](https://github.com/armanpreet-singh/meowCord/actions/runs/48774573894) passed 269/269 steps on implementation commit `b788b69591a670091a2271df6e51db5b84e9d899`. Artifact [16519545246](https://github.com/armanpreet-singh/meowCord/actions/runs/48774573894/artifacts/16519545246) is 11,222,728 bytes, SHA-256 `9635612c30025eb3aaad3579e23fb56154d529e2aaba0ea4fda194b9fb6b7e81`; ZIP integrity passed and all 84 manifest files (626/626 references) passed independent size/SHA-256 checks with zero missing or mismatched files. The published `drm-fourcc-2.2.0.crate` is 12,192 bytes and its SHA-256 exactly matches the Slint Cargo.lock checksum `0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4`. Its archive has 14 regular entries, zero unsafe/special entries, includes `build.rs`, and contains zero license/notice candidate files. The four-row upstream source CSV has a consistent schema; Cargo.toml, README and build.rs Git blob IDs all match the pinned release. All seven upstream license/notice path probes are recorded absent. All six P0.72-specific workflow gates passed. PR #85 will be opened after the documentation-updated branch head is validated.

## Selected dependency identity

P0.72 captures the single P0.17 standard-SPDX row `slint-tokio / drm-fourcc 2.2.0`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 2.2.0 | `0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4` |

The LiveKit lockfile does not contain this package/version pair. The direct SPDX declaration is `MIT`. P0.17 records a native-build signal because the published crate includes an always-present `build.rs`.

## Pinned upstream release

- Repository declared by Cargo.toml: `https://github.com/danielzfranklin/drm-fourcc-rs`.
- Current canonical GitHub owner/repository used for immutable source retrieval: `dzfranklin/drm-fourcc-rs`.
- Release commit: `7b9f80060ffd4b35cd236437e65a17fb517d163c`, the upstream commit that bumps the minor version to 2.2.0. This commit is unsigned; no signature claim is made.
- Package path: repository root.
- Cargo.toml Git blob: `19673bcf72542828104d46d585929ae428798768`.
- README.md Git blob: `d679abcc4dd7d6cc62f13bc9f0335afec78a1aa8`.
- build.rs Git blob: `61fce854f2fa5c7fef85c4fbf7dcf14f16e8362b`.
- Cargo.toml declares `license = "MIT"` directly and does not declare `license-file`. It omits the optional `readme` key; Cargo resolves that to `README.md`, verified against the pinned README Git blob.

The pinned 2.2.0 release tree has no root `LICENSE`, `LICENSE-MIT`, `LICENSE.txt`, `COPYING`, `COPYRIGHT`, `NOTICE` or `UNLICENSE` file. The root LICENSE present in a later upstream repository snapshot is not attributed to the 2.2.0 release tree. The archive scan independently checks package-contained license/notice candidates.

## Native build-script distinction

The published package includes `build.rs`, so the P0.17 queue's native-build signal is retained as YES. The release manifest declares `default = ["std"]`; native binding generation is behind the optional `build_bindings` feature, which activates bindgen/regex dependencies. The pinned build script has a no-op default main when `build_bindings` is disabled; only the feature-enabled branch invokes code generation and `clang`/bindgen. This evidence does not claim the optional native-generation path is enabled by default.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-DrmFourcc220CrateArchiveEvidence.ps1`
- `Test-DrmFourcc220CrateArchiveEvidence.ps1`
- `Export-DrmFourcc220UpstreamSourceEvidence.ps1`
- `Test-DrmFourcc220UpstreamSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering exact archive capture, archive fixtures, archive/lockfile verification, pinned Cargo.toml/README/build.rs capture, source fixtures and release license-text absence verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, dependency selection or package version was changed.

## Disposition

- The selected P0.17 row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 generated package-review rows remain OPEN.
- The direct MIT metadata and absent license text are retained as facts/evidence gaps, not license compatibility clearance or redistribution approval.
- The optional native build path and its toolchain implications remain subject to human review.

## Next action

Exact-head inventory, archive checksum/build.rs checks, all seven source-absence probes, four-row CSV schema regression and independent artifact audit have passed. Synchronize the handoff/roadmap/changelog/audit documents, validate that documentation-updated head, then open PR #85 against main. Do not merge without repository-owner authorization.
