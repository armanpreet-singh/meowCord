# P0.91: walkdir 2.5.1 archive and source evidence

**Status:** Merged through PR #113 as `93266476202f6c712fab5e3a8f98c02b22c1a4b0`. Dedicated archive/source, Dependency License Inventory and LiveKit Windows exact-head checks all passed. Human license review remains open; both P1 package-review rows remain OPEN.

## Scope and queue records

P0.91 covers `walkdir 2.5.1` in both `livekit-windows` and `slint-tokio`. The regenerated dependency inventory contains two P1 rows classified `LEGACY_SEPARATOR_SOURCE_TEXT / OPEN`, one per PoC.

Both `poc/livekit-windows/Cargo.lock` and `poc/slint-tokio-windows/Cargo.lock` pin the same crates.io archive checksum:

`b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`

The original Cargo manifest value is `Unlicense/MIT`. Preserve it verbatim as `UNRESOLVED_LEGACY_SLASH`; keep both package-review rows OPEN. Existing package-local candidates in the dependency inventory are `COPYING`, `LICENSE-MIT` and `UNLICENSE` for each project. No native build signal is recorded for this package. Candidate hashes recorded by the inventory are:

| Candidate | SHA-256 |
|---|---|
| `COPYING` | `01c266bced4a434da0051174d6bee16a4c82cf634e2679b6155d40d75012390f` |
| `LICENSE-MIT` | `0f96a83840e146e43c0ec96a22ec1f392e0680e6c1226e6f3ba87e0740af850f` |
| `UNLICENSE` | `7e12e5df4bae12cb21581ba157ced20e1986a0508dd10d0e8a4ab9a4cf94e85c` |

## Candidate pinned upstream

The published manifest identifies `https://github.com/BurntSushi/walkdir`. The annotated upstream tag `2.5.1` object is `7ffe585c4d460a7bea8a7dda5aeaedcc9db99f3d`, and GitHub reports its signature as verified. The tag resolves to candidate commit:

`c00aa730c3e58ebe9677052c5f123f80d53fc9ff`

The commit's root `Cargo.toml` declares package `walkdir 2.5.1`, the same repository URL and raw `Unlicense/MIT` value. The pinned README and COPYING describe MIT or Unlicense as available at the recipient's option; the root contains `COPYING`, `LICENSE-MIT` and `UNLICENSE`. This tag is a candidate source identity only until the published crate's own `.cargo_vcs_info.json` is shown to pin it and all original published members are crosswalked.

## Engineering implementation

The P0.91 branch is `audit/p0-91-walkdir-2-5-1-archive-source-evidence`, based on P0.90 merge commit `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`.

The implementation adds:
- `scripts/windows/Export-WalkDir251ArchiveEvidence.ps1`
- `scripts/windows/Export-WalkDir251SourceEvidence.ps1`
- `scripts/windows/Invoke-WalkDir251Evidence.ps1`
- `scripts/windows/Test-WalkDir251ArchiveEvidence.ps1`
- `scripts/windows/Test-WalkDir251EvidenceScripts.ps1`
- `.github/workflows/p0-91-walkdir-evidence.yml`

The archive exporter checks the exact published archive against both Cargo.lock records independently, validates archive member paths/types/duplicates and package metadata, and preserves the three candidate texts. The source exporter requires Cargo VCS metadata to match the immutable candidate commit at repository root and crosswalks every original published source member by byte size, SHA-256 and Git blob SHA-1. Positive and negative fixtures cover the shared-lock success case, each lock mismatch, raw license drift, missing candidate license text and absent VCS metadata.

No Cargo manifest, Cargo.lock, dependency declaration, package-review queue status, runtime source or license metadata is changed.

## Validation results

The dedicated Windows workflow passed all 10 steps on the branch push [50486579867](https://github.com/armanpreet-singh/meowCord/actions/runs/50486579867) and on the exact PR head [50486849393](https://github.com/armanpreet-singh/meowCord/actions/runs/50486849393).

The published `walkdir-2.5.1.crate` is 25,486 bytes and SHA-256 `b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`, matching both Cargo.lock records. The archive contains 21 members, all regular files or directories. Cargo VCS metadata is present, pins `c00aa730c3e58ebe9677052c5f123f80d53fc9ff`, and has an empty `path_in_vcs` value, identifying the repository-root package. The raw Cargo manifest expression remains `Unlicense/MIT`.

The 21-row archive/source crosswalk has 18 original-source matches and three generated Cargo metadata records. All 18 source matches agree by byte size, SHA-256 and Git blob SHA-1. The `COPYING`, `LICENSE-MIT` and `UNLICENSE` candidates all match pinned source and their regenerated package-review queue SHA-256 values. All 27 entries in the upstream evidence manifest are present and match recorded sizes and hashes. No links or non-regular archive members are present.

Branch push artifact [17309436518](https://github.com/armanpreet-singh/meowCord/actions/runs/50486579867/artifacts/17309436518), 106,842 bytes, SHA-256 `c1e1a78c08da26c0bfc07459127eeb111ae0f22b1648c088764b98520cc7bb4a`, was downloaded, matched GitHub's artifact digest and passed ZIP integrity testing.

Exact PR-head artifact [17308344863](https://github.com/armanpreet-singh/meowCord/actions/runs/50486849393/artifacts/17308344863), 106,842 bytes, SHA-256 `504987ceb1e478e49b1994db91042196ca91d2b2eac6444646ced26a43ceffdb`, was independently downloaded, matched GitHub's digest and passed ZIP integrity testing. All archive, crosswalk, candidate-hash and evidence-manifest checks were repeated against the PR-head artifact.

PR [#113](https://github.com/armanpreet-singh/meowCord/pull/113) merged on 2026-12-19 at 12:47:06 UTC as `93266476202f6c712fab5e3a8f98c02b22c1a4b0`, from synchronized exact PR head `0b3c585021d474a648a330dddd2287a50963196c`. The dedicated archive/source workflow [50487864343](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343) passed all 10 steps, Dependency License Inventory [50487864386](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864386) passed all 294 steps, LiveKit Windows MSVC [50487864371](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371) passed all 31 steps, and MergeGuard merged the PR as `FunctionFox-star`.

The exact final PR-head artifact [17309522128](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343/artifacts/17309522128), 106,842 bytes, SHA-256 `9ab4f5e431bf5b55bcfcf06f9e3f6d739767f28a8aa6aac3c0a9b569ace4e545`, was independently downloaded, digest-verified and ZIP-tested. The final post-merge mainline Inventory [50489179215](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215) passed 294/294. Its 18,444,595-byte artifact [17309504887](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215/artifacts/17309504887), SHA-256 `cb1c4c4716fbb5a465b085ccae134ce49945aab1d2e6a4fd923a0da39e60008e`, was independently downloaded, matched GitHub metadata and passed ZIP integrity testing.

The LiveKit workflow uploaded compact WebRTC provenance artifact [17310033067](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371/artifacts/17310033067), 11,067,425 bytes, SHA-256 `3182e85e777059721ef2f86f6692c6e4be6f24a628ec786edd58284a43239d6c`; it was downloaded, digest-verified and ZIP-tested. The separate native payload artifact [17310356437](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371/artifacts/17310356437), 243,727,207 bytes, SHA-256 `b722762f58772921fe3325d200bcb4dd5b55e05c298a67a02107bdc57285fab4`, is recorded from GitHub artifact metadata; it was not independently downloaded in this reconciliation.

## License and review boundary

Preserve `Unlicense/MIT` exactly as `UNRESOLVED_LEGACY_SLASH`. The upstream README and COPYING contain either-at-option wording, but source evidence is not license selection, legal clearance or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN.


## Next selected evidence task: P0.92

P0.92 targets the shared `version_check 0.9.5` dependency. Both Cargo.lock files use SHA-256 `0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a`; each package inventory contains `LICENSE-APACHE` and `LICENSE-MIT` candidates. Raw Cargo metadata is `MIT/Apache-2.0`. The upstream `SergioBenitez/version_check` tag `v0.9.5` points to unsigned commit `d77ef9f27cc336719b2d839d09ee6635dd22f758`. The exact published archive VCS metadata and complete source crosswalk remain unverified. Preserve the legacy slash expression and keep both P1 rows OPEN.