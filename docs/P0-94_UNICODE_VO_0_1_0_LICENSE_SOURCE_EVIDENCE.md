# P0.94: unicode-vo 0.1.0 Archive and Pinned-Source Evidence

**Status:** Exact archive/source capture is being implemented on branch `audit/p0-94-unicode-vo-0-1-0-archive-source-evidence`; validation pending.
**Selection:** Mainline Dependency License Inventory artifact [17364921688](https://github.com/armanpreet-singh/meowCord/actions/runs/50622411234/artifacts/17364921688), SHA-256 `1b847e5c5a099de32f6719e6cc11a765445c4dadefa39c3ea12e5fa7229729a3`. The package-review queue contains 839 rows, all OPEN.
**Target:** `slint-tokio / unicode-vo 0.1.0`, P1 / `LEGACY_SEPARATOR_SOURCE_TEXT` / OPEN.
**Cargo.lock package checksum:** `b1d386ff53b415b7fe27b50bb44679e2cc4660272694b7b6f3326d8480823a94`.
**Upstream repository:** `https://github.com/RazrFalcon/unicode-vo`; the published package and Cargo VCS metadata will be validated against the archive.
**Raw Cargo license expression:** `MIT/Apache-2.0`, retained verbatim as `UNRESOLVED_LEGACY_SLASH`.
**Inventory candidates:** `LICENSE-APACHE`, SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT`, SHA-256 `0b5f24524360e15bcf9fb79bca875f5aa62f01f94f2988e23238c7ec0e6e8784`.
**Native build/link signal:** false.

## Scope and method

- Fetch only the locked `unicode-vo-0.1.0.crate` from Cargo's registry cache and verify its exact SHA-256 against the unique `unicode-vo` row in `poc/slint-tokio-windows/Cargo.lock`.
- Validate package identity, repository metadata, original and normalized manifests, raw license text and `.cargo_vcs_info.json`.
- Reject unsafe archive paths, duplicate members, links, special archive entries and extracted reparse points.
- Preserve both package-local license files.
- Read the immutable Git commit and package path from archive VCS metadata; crosswalk every non-generated published member against that exact source tree by byte size, SHA-256 and Git blob SHA-1. Classify Cargo-generated metadata separately.
- Capture pinned source license/README probes and hash all evidence outputs.
- Docs.rs package metadata states that Apache-2.0 or MIT is available at the recipient's option. Preserve that wording as source evidence only and keep the P1 review row OPEN pending human review.

## Validation

The dedicated Windows workflow runs `cargo fetch --locked` against the Slint/Tokio manifest, PowerShell parser checks, positive and negative archive fixtures, archive checksum verification, pinned Git source crosswalk, both package LICENSE checks and evidence-manifest generation. Exact workflow results, pinned commit and artifact digest will be recorded after GitHub Actions verifies them.

## Review boundary

P0.94 is an evidence-capture task only. Keep the P1 package-review row OPEN. Do not rewrite Cargo metadata, normalize the raw license value, infer license compatibility, or claim legal clearance or redistribution approval. No Cargo.toml, Cargo.lock, dependency selection or runtime source changes are in scope. P0.83 remains separately blocked on the project owner's explicit license/distribution decision for repository-owned workspace packages. Physical P0.2/P0.3 Windows acceptance is not addressed by this dependency evidence task.
