# P0.91: walkdir 2.5.1 archive and source evidence

**Status:** Implementation prepared on the P0.91 feature branch. Exact archive capture, published Cargo VCS metadata, complete source crosswalk, dedicated Windows validation and artifact inspection are pending. Human license review remains open.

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

Pending exact-head Windows workflow and artifact review. No archive size, VCS commit, member count or source crosswalk result is asserted until the published registry archive is captured from the Windows Cargo cache and independently inspected.

## License and review boundary

Preserve `Unlicense/MIT` exactly as `UNRESOLVED_LEGACY_SLASH`. The upstream README and COPYING contain either-at-option wording, but source evidence is not license selection, legal clearance or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN.
