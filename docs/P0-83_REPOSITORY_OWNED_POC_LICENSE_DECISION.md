# P0.83: Repository-Owned PoC License Decision and Implementation

**Status:** Complete for the owner-approved project license decision, repository-owned package metadata, and exact-head/post-merge inventory validation. Slint attribution remains a separate binary-distribution gate.
**Decision date:** 2026-12-23
**Copyright notice:** Copyright © 2027 Armanpreet Singh

## 1. Owner-approved decision

The project owner selected the following licensing route for MeowCord:

| Scope | Selected terms |
|---|---|
| Original MeowCord source and documentation | MIT License |
| meowCord LiveKit Windows PoC package | MIT License |
| meowCord Slint/Tokio Windows PoC package | MIT License |
| Slint 1.19.1 framework when integrated into the desktop application | Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 |
| Copyright notice | Copyright © 2027 Armanpreet Singh |

The MIT license applies to original MeowCord-authored material. It does not relicense Slint, LiveKit, WebRTC, or other third-party dependencies. Each dependency retains its own license and notice obligations.

The Slint route is separate from the project MIT license. The selected version 2.0 terms permit distribution of Slint as part of a desktop, mobile, or web application, subject to attribution and the stated limitations. It does not permit distribution of Slint alone, use in embedded systems, or distribution of an application that exposes Slint APIs.

Authoritative references:

- [Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0](https://slint.dev/legal/royalty-free/2.0/)
- [Slint 1.19.1 versioned license text](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/LicenseRef-Slint-Royalty-free-2.0.md)
- [Slint AboutSlint widget documentation](https://docs.slint.dev/latest/docs/slint/reference/std-widgets/misc/aboutslint/)

## 2. Copyright and distribution scope

The project owner supplied **Armanpreet Singh** as the copyright holder name and **2027** as the copyright year.

The repository and source code remain public. GitHub Releases and the project website are public download channels. Public source access and public downloads are intentional and are not gated by beta invitations.

Both repository-owned PoC packages remain **publish = false**; that Cargo setting prevents registry publication but is not the project license. Their manifests must accurately declare MIT, and the repository must carry the authoritative root MIT license text.

## 3. Slint attribution requirement

Before distributing a binary that includes Slint under the selected royalty-free route, at least one of the following must be implemented:

1. Display the AboutSlint widget in an About screen or dialog accessible from the application's top-level menu. If there is no such screen or dialog, display the widget in the splash screen.
2. Display the Slint attribution badge so that it is easily found on a public webpage, preferably the application's binary download page.

**Planned implementation:** add AboutSlint to the application's top-level About dialog. If binaries are made available before that dialog exists, use the badge on the public download page instead. An attribution requirement written in documentation is not a substitute for actually displaying the widget or badge.

Preserve Slint's own license notices. Do not treat the root MIT license as a license for Slint or any other third-party dependency.

### Attribution implementation checkpoint

P0.111 adds Slint 1.19.1's `AboutSlint` widget to the existing Slint/Tokio Windows PoC. The widget is reachable through the top-level `Help → About meowCord` menu and the About screen's Back button returns to the task screen. The implementation imports the widget from the version-pinned `std-widgets.slint`; no dependency or lockfile change is required.

This is a PoC-level implementation only. It does not establish that a future production client has the required attribution surface, and it does not authorize binary distribution by itself. The production client must preserve the accessible top-level About route, or use the approved public-download-page badge alternative. The P0.111 code has not been compiled or manually exercised because the project owner requested that testing remain postponed on 2026-12-28.

## 4. Official beta access boundary

The approved distribution model is:

- Website: public.
- GitHub Releases: public.
- Source repository: public.
- Creating an official beta voice room: invitation required.
- Joining an official beta voice room: invitation required.
- LiveKit token issuance: authorized participants only.

The trusted backend must validate invitation and participant authorization before room creation, room joining, or token issuance. The LiveKit API secret must remain server-side. Tokens must be short-lived and scoped to the intended room and participant permissions.

This invite gate applies to the official MeowCord beta service. It does not override MIT rights to fork, modify, or self-host original project code. Invitation format, expiry, revocation, and rotation behavior remain unspecified.

## 5. Repository implementation and merge records

PR [#131](https://github.com/armanpreet-singh/meowCord/pull/131) merged as `b55e2ed5f179709de88f7409f8aaf3c81be69cf9` and applied the approved project-owned license metadata:

- Add the root MIT LICENSE with the approved copyright notice.
- Add MIT license metadata to both PoC Cargo manifests.
- Include package-local copies of the MIT license text in both PoC package directories so the package inventory can capture the corresponding evidence.
- Update product, roadmap, handoff, and acceptance documentation with the selected Slint route and beta access boundary.

No runtime audio code, UI behavior, backend, invitation service, LiveKit credentials, or third-party dependency license declaration was changed by PR #131. PR [#132](https://github.com/armanpreet-singh/meowCord/pull/132), merged as `f41eaaa50aab15ab6c93ce5a95373ecfe765483d`, updated the dedicated inventory regression to run when either PoC manifest or package-local LICENSE file changes, added assertions for both repository-owned MIT workspace packages, and connected the regression to MergeGuard.

## 6. Validation results

The owner-approved package metadata and inventory validation are complete.

1. Both Cargo workspace packages report `MIT`; their root and package-local license files are byte-identical (1,071 bytes each; Git blob SHA-1 `dc7e2ee6c0d2018604c89d6286bf98858fc8d556`).
2. Exact-head Dependency Inventory regression [51544350783](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783) passed. It verifies one workspace row per package, the exact `MIT` expression, one package-local `LICENSE` evidence record, and an SPDX `VALID` result with `MIT`.
3. The exact-head regression artifact [17751480895](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783/artifacts/17751480895) was uploaded successfully.
4. The existing Slint/Tokio and LiveKit Windows workflows passed on PR #131 exact head [51334720056](https://github.com/armanpreet-singh/meowCord/actions/runs/51334720056) and [51334720108](https://github.com/armanpreet-singh/meowCord/actions/runs/51334720108), then on merged `main` [51335826421](https://github.com/armanpreet-singh/meowCord/actions/runs/51335826421) and [51335826425](https://github.com/armanpreet-singh/meowCord/actions/runs/51335826425).
5. PR #132 added manifest and package LICENSE path triggers and MergeGuard integration. Its exact-head workflow syntax check [51544350779](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350779) and post-merge syntax check [51544788512](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788512) passed. The post-merge main inventory regression [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270) passed and uploaded artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237). MergeGuard merged PR #132 as `f41eaaa50aab15ab6c93ce5a95373ecfe765483d`.

P0.83 is complete for the selected project license decision and repository-owned package metadata. The Slint AboutSlint widget or public-page attribution badge remains mandatory before distributing binaries. The wider third-party queue, the thirteen Slint custom-reference rows, and native/WebRTC human notice review remain separate open work. This decision is not a blanket legal compatibility approval for third-party dependencies.
