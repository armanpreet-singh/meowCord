# P0.83: Repository-Owned PoC License Decision and Implementation

**Status:** Owner decision recorded; implementation and exact-head validation in progress.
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

## 5. Repository implementation in this change

This branch records the approved decision and applies the corresponding project-owned license metadata:

- Add the root MIT LICENSE with the approved copyright notice.
- Add MIT license metadata to both PoC Cargo manifests.
- Include package-local copies of the MIT license text in both PoC package directories so the package inventory can capture the corresponding evidence.
- Update product, roadmap, handoff, and acceptance documentation with the selected Slint route and beta access boundary.

No runtime audio code, UI behavior, backend, invitation service, LiveKit credentials, or third-party dependency license declaration is changed by this decision update.

## 6. Validation required before P0.83 can close

1. Confirm both PoC manifests report the intended MIT license through Cargo metadata.
2. Run the dedicated Dependency License Inventory workflow on the exact PR head.
3. Inspect the regenerated queue and verify both repository-owned P0 workspace rows have the intended MIT declaration and captured package-local license evidence.
4. Run the LiveKit Windows workflow and required repository merge checks on the exact PR head.
5. Verify the same checks after merge before marking P0.83 complete.

P0.83 remains open until these checks pass and the inventory evidence is reviewed. The wider 839-row third-party queue, the thirteen Slint custom-reference rows, and native/WebRTC human notice review remain separate open work. This decision is not a blanket legal compatibility approval for third-party dependencies.
