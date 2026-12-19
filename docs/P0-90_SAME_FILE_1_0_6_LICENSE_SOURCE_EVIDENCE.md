# P0.90: same-file 1.0.6 archive and source evidence

**Status:** Merged through PR #111 as `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`. Dedicated archive/source capture, exact-head Dependency License Inventory, LiveKit Windows MSVC and MergeGuard all passed. Human license review remains open; both P1 queue rows remain OPEN.

## Scope and queue records

P0.90 covers same-file 1.0.6 in both livekit-windows and slint-tokio. The generated dependency review inventory contains two P1 rows classified LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, one per PoC.

Both poc/livekit-windows/Cargo.lock and poc/slint-tokio-windows/Cargo.lock pin the same crates.io archive checksum:

93fc1dc3aaa9bfed95e02e6eadabb4baf7e3078b0bd1b4d7b6b0b68378900502

The original Cargo manifest value is Unlicense/MIT. Preserve it verbatim and keep both package-review rows OPEN. Evidence that upstream describes an either-at-recipient-option grant is a review lead, not a license decision, SPDX normalization, redistribution approval or legal clearance.

The dependency inventory reports three package-local candidates for each project: COPYING, LICENSE-MIT and UNLICENSE. It reports no native build signal for this package.

## Pinned upstream evidence

The published package manifest identifies https://github.com/BurntSushi/same-file.

The annotated upstream tag 1.0.6 resolves to commit:

5799cd323b8eefd17a089c950dac113f66c89c9e

The annotated tag object is 2bcb146601f1aa991eeb5146f093237363e7ca0b. GitHub reports the tag signature as verified. The commit changes the package manifest version from 1.0.5 to 1.0.6.

The exact tag's Cargo.toml preserves Unlicense/MIT. Its README says the project is dual-licensed under MIT or the Unlicense; COPYING states that the code may be used under either license. The package-level LICENSE-MIT and UNLICENSE files are separate evidence candidates. All three files are retained and matched to the immutable source tree.

## Engineering implementation

The P0.90 branch is audit/p0-90-same-file-1-0-6-archive-source-evidence.

The implementation reuses scripts/windows/PinnedGitSourceEvidence.psm1 and adds:

- scripts/windows/Export-SameFile106ArchiveEvidence.ps1
- scripts/windows/Export-SameFile106SourceEvidence.ps1
- scripts/windows/Invoke-SameFile106Evidence.ps1
- scripts/windows/Test-SameFile106ArchiveEvidence.ps1
- scripts/windows/Test-SameFile106EvidenceScripts.ps1
- .github/workflows/p0-90-same-file-evidence.yml

The archive exporter emits one shared archive record and a separate two-row lockfile verification CSV. It validates the exact same-file crate against both project lockfiles independently. It rejects unsafe or duplicate archive entries, non-regular members, links/reparse points, metadata drift and missing candidate license files. The source exporter requires the published Cargo VCS metadata to pin the release commit at repository root and crosswalks the published members against that immutable Git tree.

The archive exporter was recovered from an incomplete prior edit. Its unterminated candidate-file regex, duplicated unrelated license-candidate fragment and incorrect upstream repository string were corrected before validation.

No Cargo.lock, dependency declaration, source code, package-review queue status or license expression is changed.

## Validation results

Exact-head dedicated Windows workflow [50475175455](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455) passed on commit edc128772a192b76de42d969c35e1139912921f0.

The workflow completed both locked Cargo fetches, PowerShell parser validation, positive and negative archive fixtures, exact archive/source evidence capture and artifact upload. The fixture suite covers both project lockfile matches, primary and secondary checksum drift, raw-license drift, missing UNLICENSE and absent VCS metadata handling.

GitHub artifact [17304053771](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455/artifacts/17304053771) is 54,166 bytes with GitHub SHA-256:

232ad1979690ff4261de035dff2cd08f79c99de0d1186c63e3b35f1c26b1f678

The artifact ZIP was downloaded, independently SHA-256 verified against GitHub's digest and passed ZIP integrity testing.

Independent artifact inspection confirmed:

- The exact 10,183-byte same-file 1.0.6 crate has SHA-256 93fc1dc3aaa9bfed95e02e6eadabb4baf7e3078b0bd1b4d7b6b0b68378900502.
- Both LiveKit and Slint Cargo.lock records independently match that same checksum.
- The crate has 16 members, all regular files; no links are present.
- COPYING, LICENSE-MIT and UNLICENSE are all present.
- Cargo VCS metadata pins 5799cd323b8eefd17a089c950dac113f66c89c9e at repository root.
- The 16-row source crosswalk contains 13 source matches and 3 generated Cargo metadata records. Every source match agrees by byte size, SHA-256 and Git blob SHA-1.
- All 22 entries in the captured source evidence manifest were present and matched their recorded byte size and SHA-256.

No Rust application build, latency, memory or CPU measurement is part of this evidence-only task.

## License and review boundary

Preserve the original Cargo expression Unlicense/MIT as UNRESOLVED_LEGACY_SLASH. The upstream README and COPYING provide explicit either-at-option wording, but this evidence does not itself grant legal clearance or approve redistribution. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN pending human review.

## Post-merge validation

PR [#111](https://github.com/armanpreet-singh/meowCord/pull/111) merged on 2026-12-19 at 10:32:58 UTC as `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`, from exact PR head `9a9d8764e02f528112e396bff08a93ef0f6ccee6`.

- Dependency License Inventory [50475703071](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071): passed 294/294.
- LiveKit Windows MSVC [50475703082](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703082): passed 31/31.
- Dedicated archive/source workflow [50475703117](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117): passed.
- MergeGuard [50475703143](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703143): passed and merged the PR.

The dedicated same-file artifact [17304578986](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117/artifacts/17304578986), 54,166 bytes, has SHA-256 `f13f15ef7d012622488c7e69d11994e1175169fa61936a09f747e217ba535480`. The inventory artifact [17304639503](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071/artifacts/17304639503), 18,444,586 bytes, has SHA-256 `92c7dbee8d02c00c04ff55d698726810ff28e5d985c438710a5e2b4687e7aeea`; it was downloaded, digest-verified against GitHub metadata and ZIP-tested. Both P1 review records remain OPEN.

## Next action

P0.91 is selected: capture the shared `walkdir 2.5.1` archive and pinned source for both Windows PoCs. Both Cargo.lock files use SHA-256 `b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`. Preserve `Unlicense/MIT`, verify upstream identity and source commit from the published archive, and keep both P1 rows OPEN.
