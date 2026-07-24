# GitHub Enterprise Managed Users with Microsoft Entra ID

Detailed implementation guidance for a mining enterprise that wants:

- true single sign-on (SSO) through Microsoft Entra ID;
- corporate-owned and centrally managed GitHub identities;
- automated joiner, mover, and leaver processing;
- controlled contractor access; and
- resilient access from corporate offices, remote mine sites, and engineering environments.

This independent guide was prepared for the Hancock Iron Ore (HIO) scenario using only public information. It is not an official HIO, GitHub, or Microsoft publication and does not imply endorsement. It contains no tenant identifiers, credentials, internal network ranges, employee data, or customer configuration. Obtain customer approval before presenting or adapting it as an HIO deliverable.

> **Recommended target:** a new GitHub Enterprise Cloud enterprise with **Enterprise Managed Users (EMU)**, **Entra OIDC** authentication, and **SCIM** provisioning through the GitHub Enterprise Managed User (OIDC) Entra gallery application.

## Executive decision

EMU is the closest match to "true SSO and corporate account user management":

- Entra provisions the GitHub account; the user does not bring a personal GitHub identity.
- The managed account authenticates only through the corporate identity provider.
- Entra controls account activation, suspension, profile attributes, enterprise role, and group membership.
- Entra security groups can be connected to GitHub teams.
- OIDC supports Entra Conditional Access Policy (CAP) integration.

EMU is not an in-place switch for an existing personal-account enterprise. GitHub requires a separate enterprise type, and an existing enterprise using personal accounts must be migrated to a new EMU enterprise with GitHub's account team.

## Important decision gates

Confirm these points before ordering or configuring EMU:

| Decision | EMU implication |
| --- | --- |
| Corporate ownership of user accounts is mandatory | Strong fit |
| Developers need to contribute to public or external GitHub repositories from their work identity | Managed accounts cannot do this; developers need a separate personal account |
| Existing GitHub enterprise uses personal accounts | A new EMU enterprise and repository migration are required |
| Public repositories, public Pages, or gists are required inside the enterprise | EMU imposes strong restrictions; reassess the enterprise type |
| Multiple EMU enterprises must use one Entra tenant | One Entra tenant supports only one OIDC EMU integration; use SAML for additional enterprises |
| IdP-initiated sign-in is required | OIDC EMU does not support IdP-initiated authentication |
| Remote sites rely on unstable or changing public IP addresses | Do not make fixed IP location the only usable access path |
| Contractors must not see enterprise-wide internal repositories | Use the EMU guest collaborator role, organization base permission `None`, repository-collaborator access, and private repositories |

## Target architecture

```mermaid
flowchart LR
    HR[HR / contractor source] --> ID[Microsoft Entra ID]
    ID --> G[Entra security groups]
    G --> APP[GitHub Enterprise Managed User OIDC enterprise app]
    APP -- OIDC SSO --> GH[GitHub Enterprise Cloud with EMU]
    APP -- SCIM users, groups, roles --> GH
    CA[Conditional Access] --> APP
    GH --> ORG[GitHub organizations]
    G --> TEAM[GitHub teams linked to IdP groups]
    TEAM --> REPO[Private and approved internal repositories]
    APPS[GitHub Apps / Actions] --> REPO
```

**Identity plane:** Microsoft Entra ID is authoritative for people, account status, enterprise role, and group membership.

**Authorization plane:** Entra groups determine enterprise and team membership; GitHub teams determine repository permissions.

**Automation plane:** Prefer GitHub Apps with short-lived installation tokens. Avoid user PATs for long-lived automation, except for the required setup-user SCIM token.

## Implementation sequence

1. [Decide and design](docs/01-decision-and-architecture.md).
2. [Prepare and secure Microsoft Entra ID](docs/02-entra-tenant-and-identity-design.md).
3. [Configure GitHub EMU, OIDC, and SCIM](docs/03-github-enterprise-setup.md).
4. [Pilot and cut over](docs/04-pilot-and-cutover-runbook.md).
5. [Operate, monitor, and recover](docs/05-operations-security-and-recovery.md).
6. [Troubleshoot common failures](docs/06-troubleshooting.md).
7. [Use the implementation checklists](docs/07-validation-checklists.md).
8. [Review the first-party source register](docs/sources.md).

## Mining-specific design principles

- **One human, one managed identity.** Do not use shared shift, control-room, or generic engineer accounts.
- **Separate IT and OT paths.** GitHub administration and software engineering access should not create a new route into operational technology networks.
- **Design for remote connectivity.** Test satellite, carrier, VPN, proxy, and internet failover paths before enforcing location policies.
- **Use private by default.** A regular enterprise user who belongs to an organization can access internal repositories across the enterprise. Set organization base permission to `None` and use private repositories for operationally sensitive code and data.
- **Treat contractors as guests.** Use the guest collaborator role, repository-collaborator access instead of organization membership where possible, named sponsors, expiry dates, and recurring access reviews.
- **Protect emergency access.** Maintain separate Entra emergency accounts and the GitHub EMU setup user. They solve different failure modes.
- **Keep automation non-human.** Use GitHub Apps and workload identity patterns rather than employee PATs.
- **Keep runners out of OT.** Do not place self-hosted GitHub Actions runners on operational-technology, mine-control, or safety-system network segments.
- **Test offboarding.** A successful design must confirm GitHub suspension, not merely that Entra sent a request. A quarantined provisioning job can delay account suspension.

## Scope and disclaimer

This is an implementation reference, not a substitute for HIO security architecture, legal, privacy, records-management, procurement, or change-management approval. Product behavior and portal labels can change. The source material was reviewed on **2026-07-24** against GitHub Enterprise Cloud `@latest` documentation and live Microsoft Learn documentation.
