# P0.40 objc2-app-kit 0.2.2 Crate Archive and Source License Evidence

## 1. Scope

P0.40 captures the single slint-tokio package-review row for objc2-app-kit 0.2.2.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | Native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-app-kit | 0.2.2 | e4e89ad9e3d7d297152b17d39ed92cd50ca8063a89a9fa569046d41568891eff | MIT | No |

No Cargo manifest, lockfile, dependency declaration, SPDX expression, feature or build configuration changed.

## 2. Exact published archive and source identity

The exact objc2-app-kit-0.2.2.crate archive is 337,435 bytes and its SHA-256 matches the Cargo.lock checksum. Embedded .cargo_vcs_info.json resolves to repository madsmtm/objc2, tag frameworks-0.2.2, commit e282618be4c3a3b9542957e0c8540e9588472ce8, path framework-crates/objc2-app-kit.

The pinned package manifest directly declares license = "MIT" and the repository URL. The versioned root LICENSE.txt contains the MIT grant and conditions. The published archive itself contains zero license/notice candidates. Root source text does not establish that a license file is included in the package archive or in a downstream redistribution bundle.

The artifact crosswalk contains one unique slint-tokio lockfile row. All 8 archive compact-manifest entries and all 4 pinned-source compact-manifest entries passed independent byte-size and SHA-256 verification. All three pinned source files matched their Git blob SHA-1 values.

## 3. Validation

- Exact-head dependency inventory [48062622098](https://github.com/armanpreet-singh/meowCord/actions/runs/48062622098): success, 88/88 steps.
- Exact-head LiveKit Windows [48062621958](https://github.com/armanpreet-singh/meowCord/actions/runs/48062621958): success, 30/30 steps, including MSVC Release linking.
- Post-merge dependency inventory [48065537198](https://github.com/armanpreet-singh/meowCord/actions/runs/48065537198): success, 88/88 steps on merge commit 5b5595ba5afcf11079c440476caf5e1de1c64a26.
- Post-merge artifact [16168997826](https://github.com/armanpreet-singh/meowCord/actions/runs/48065537198/artifacts/16168997826), digest sha256:d1ed742cf30455ba04c489e5e4cc963d07f370a51c0327fc6d2994bcbe5d09b1: downloaded and independently checked against GitHub's digest, archive checksum, all 8 archive manifest entries, all 4 source manifest entries and all 3 Git blob identities.

PR [#56](https://github.com/armanpreet-singh/meowCord/pull/56) merged as 5b5595ba5afcf11079c440476caf5e1de1c64a26.

## 4. Evidence boundaries and disposition

The P0.17/package review row remains OPEN because the published crate contains zero license/notice candidates. The upstream package manifest's MIT expression and root MIT source text are retained as source evidence, but do not independently cure the package-archive evidence gap or approve redistribution. All 839 package-review queue records remain OPEN. No legal approval or license selection is implied.

## 5. Pinned-source fetch reliability follow-up

The initial post-merge inventory on 2026-12-08 (run [48099727706](https://github.com/armanpreet-singh/meowCord/actions/runs/48099727706)) failed in the P0.40 source collector because its GitHub Contents API request exceeded the unauthenticated API rate limit. No source hash mismatch was reported; the exporter stopped before P0.43 ran.

Draft PR [#60](https://github.com/armanpreet-singh/meowCord/pull/60) changes the collector to fetch the archive-derived immutable commit into a temporary shallow Git object store, resolve each expected blob with `git rev-parse <commit>:<path>`, download the source from the corresponding commit-pinned raw URL, and compare the bytes' canonical Git blob SHA-1 against the Git tree object. The fixture creates a local Git repository and verifies that the tree lookup returns the canonical blob object ID. It also checks path traversal rejection and fixed repository/commit URL constraints.

This is a CI reliability correction only. It does not modify Cargo metadata or change the evidence boundary: package MIT source text still does not prove a packaged license notice or approve redistribution. PR #60 remains draft pending exact-head CI and artifact verification.