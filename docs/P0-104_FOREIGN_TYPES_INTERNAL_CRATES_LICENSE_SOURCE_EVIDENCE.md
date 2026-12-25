# P0.104 foreign-types internal crates 0.2.4 and 0.3.1 archive and pinned-source license evidence

**Status:** Dedicated Windows archive/source evidence workflow passed on exact branch head `83ff60fa69bc0c990439057e29bbfe320f7ca77f`; artifact [17849987355](https://github.com/armanpreet-singh/meowCord/actions/runs/51788773443/artifacts/17849987355) was independently downloaded, ZIP-tested and all artifact-manifest entries were checked by size and SHA-256. Full Dependency License Inventory and PR checks remain pending. Both P1 human package-license review rows remain OPEN.

**Project:** meowCord  
**PoC:** slint-tokio  
**Upstream repository:** [sfackler/foreign-types](https://github.com/sfackler/foreign-types)  
**Packages:** `foreign-types-macros 0.2.4`, `foreign-types-shared 0.3.1`  
**Raw Cargo license expression:** `MIT/Apache-2.0`  
**Review classification:** `UNRESOLVED_LEGACY_SLASH`

## Package archive and lockfile evidence

| Package | Archive size | Cargo.lock / archive SHA-256 | Original files | Generated metadata | Workspace member |
|---|---:|---|---:|---:|---|
| foreign-types-macros 0.2.4 | 8,161 bytes | `ea5190182e6915eb873ddbc16e23b711b6eb1f9c00a0d0a3a91b5f6228475225` | 6 | 3 | `foreign-types-macros/` |
| foreign-types-shared 0.3.1 | 6,006 bytes | `aa9a19cbb55df58761df49b23516a86d432839add4af60fc256da840f66ed35b` | 4 | 2 | `foreign-types-shared/` |

Both archive SHA-256 values exactly match their unique Slint/Tokio Cargo.lock registry rows. The published manifests preserve the exact raw `MIT/Apache-2.0` string. Each package contains separate `LICENSE-APACHE` and `LICENSE-MIT` candidate files. No SPDX operator is inferred from the slash.

## Immutable upstream source identity

Each published Cargo archive includes `.cargo_vcs_info.json` with its own immutable commit and package path.

| Package | Pinned upstream commit | Cargo workspace path | Source basis |
|---|---|---|---|
| foreign-types-macros 0.2.4 | `2d5077646c441fb089662e9ac439bec45c0d84b5` | `foreign-types-macros/` | Published Cargo VCS metadata |
| foreign-types-shared 0.3.1 | `bdce800c23ce73b33a337833611e0e5fdf83ce9f` | `foreign-types-shared/` | Published Cargo VCS metadata |

Every original published package file was matched to its package-local path in the corresponding immutable commit by byte size, SHA-256 and Git blob SHA-1. Generated Cargo metadata files are separately classified and are not treated as upstream source members.

## Package-local license symlink evidence

Both package members contain Git symlinks for `LICENSE-APACHE` and `LICENSE-MIT`, pointing to the corresponding repository-root license text. The evidence retains the link blob and resolved target content identity separately.

| Package entry | Git mode | Symlink target | Symlink blob SHA-1 | Resolved target |
|---|---|---|---|---|
| `foreign-types-macros/LICENSE-APACHE` | `120000` | `../LICENSE-APACHE` | `965b606f331b51d566b46025f9ff311a7aad0c12` | `LICENSE-APACHE`, blob `8f71f43fee3f78649d238238cbde51e6d7055c82` |
| `foreign-types-macros/LICENSE-MIT` | `120000` | `../LICENSE-MIT` | `76219eb72e8524f15c21ec93b9b2592da49b5460` | `LICENSE-MIT`, blob `bb76d014691e20537c55581b7618be5b5de67df8` |
| `foreign-types-shared/LICENSE-APACHE` | `120000` | `../LICENSE-APACHE` | `965b606f331b51d566b46025f9ff311a7aad0c12` | `LICENSE-APACHE`, blob `8f71f43fee3f78649d238238cbde51e6d7055c82` |
| `foreign-types-shared/LICENSE-MIT` | `120000` | `../LICENSE-MIT` | `76219eb72e8524f15c21ec93b9b2592da49b5460` | `LICENSE-MIT`, blob `bb76d014691e20537c55581b7618be5b5de67df8` |

## Build metadata and review boundary

- Neither package has a Cargo `build.rs` or a native-build signal in the captured package archive.
- `foreign-types-macros/src/build.rs` is an ordinary source file, not a Cargo build script.
- Both packages declare no new legal conclusion in this evidence task. Their raw `MIT/Apache-2.0` expression remains unchanged and classified `UNRESOLVED_LEGACY_SLASH`.
- The two P1 / LEGACY_SEPARATOR_SOURCE_TEXT human license-review rows remain OPEN. Captured candidate files and pinned-source identity are engineering evidence, not license choice, legal approval or redistribution clearance.

## Verified Windows run and artifact

- **Branch:** `audit/p0-104-foreign-types-internal-crates-evidence`.
- **Exact code head:** `83ff60fa69bc0c990439057e29bbfe320f7ca77f`.
- **Dedicated Windows workflow:** [51788773443](https://github.com/armanpreet-singh/meowCord/actions/runs/51788773443), completed successfully. Locked Cargo fetch, parser checks, offline fixtures, both archive/source captures and upload passed.
- **Artifact:** [17849987355](https://github.com/armanpreet-singh/meowCord/actions/runs/51788773443/artifacts/17849987355), 87,861 bytes.
- **Independent artifact SHA-256:** `136bd59752d2c0c609f3a3deca23034177b9f828d4fd7b5892556a7801f8250f`.
- **Integrity checks:** ZIP integrity passed; 58 top-level artifact manifest entries and 26 pinned-source manifest entries were independently verified for exact size and SHA-256. All 10 original package files match their pinned source commits; five generated metadata rows are separately classified.
- **Full Dependency License Inventory:** push run [51788773437](https://github.com/armanpreet-singh/meowCord/actions/runs/51788773437) was still running at the time of this checkpoint. Its completion and the exact-head PR checks remain required before merge.

