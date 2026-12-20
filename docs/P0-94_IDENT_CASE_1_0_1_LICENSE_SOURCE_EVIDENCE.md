# P0.94: ident_case 1.0.1 Archive and Pinned-Source Evidence

**Status:** Implementation added on branch `audit/p0-94-ident-case-1-0-1-archive-source-evidence`; exact Windows validation pending.
**Selection:** Mainline Dependency License Inventory run [50622411234](https://github.com/armanpreet-singh/meowCord/actions/runs/50622411234), artifact [17364921688](https://github.com/armanpreet-singh/meowCord/actions/runs/50622411234/artifacts/17364921688), independently verified against SHA-256 `1b847e5c5a099de32f6719e6cc11a765445c4dadefa39c3ea12e5fa7229729a3`. The package-review queue contains 839 rows, all OPEN.
**Target:** `livekit-windows / ident_case 1.0.1`, P1 / `LEGACY_SEPARATOR_SOURCE_TEXT` / OPEN.
**Cargo.lock SHA-256:** `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39`.
**Expected upstream repository:** `https://github.com/TedDriggs/ident_case`; the exporter checks the published package manifest and Cargo VCS-pinned source identity.
**Raw Cargo license expression:** `MIT/Apache-2.0`, retained verbatim as `UNRESOLVED_LEGACY_SLASH`.
**Inventory candidate:** one package-local `LICENSE`, SHA-256 `508a77d2e7b51d98adeed32648ad124b7b30241a8e70b2e72c99f92d8e5874d1`; the captured text begins with MIT License terms.
**Native build/link signal:** false.

## Scope and method

- Fetch the locked `ident_case-1.0.1.crate` from Cargo's registry cache and verify its exact SHA-256 against the unique LiveKit Windows Cargo.lock row.
- Validate package identity, repository metadata, original and normalized manifests, raw license text and `.cargo_vcs_info.json`.
- Reject unsafe archive paths, duplicate members, links, special archive entries and extracted reparse points.
- Preserve the one published package-local `LICENSE` file.
- Read the immutable Git commit and package path from archive VCS metadata; crosswalk every non-generated published member against that exact source tree by byte size, SHA-256 and Git blob SHA-1. Classify Cargo-generated metadata separately.
- Capture pinned source license/readme probes and hash all evidence outputs.
- Do not interpret the slash in `MIT/Apache-2.0` as SPDX `OR` or `AND`. One package-local file beginning with MIT terms is evidence for review, not an automatic resolution of the manifest string.

## Validation

The dedicated Windows workflow runs `cargo fetch --locked`, PowerShell parser checks, positive and negative archive fixtures, archive checksum verification, pinned Git source crosswalk, package LICENSE verification and evidence-manifest generation. Exact workflow results, pinned commit and artifact digest will be recorded after GitHub Actions verifies them.

## Review boundary

P0.94 is an evidence-capture task only. Keep the P1 package-review row OPEN. Do not rewrite Cargo metadata, normalize the raw license value, infer license compatibility, or claim legal clearance or redistribution approval. No Cargo.toml, Cargo.lock, dependency selection or runtime source changes are in scope. P0.83 remains separately blocked on the project owner's explicit license/distribution decision for repository-owned workspace packages. Physical P0.2/P0.3 Windows acceptance is not addressed by this dependency evidence task.
