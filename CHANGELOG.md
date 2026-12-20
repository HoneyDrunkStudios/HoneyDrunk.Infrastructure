# Changelog

All notable changes to the HoneyDrunk.Infrastructure IaC surface are
recorded here. Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

- Add the development telemetry store for Pulse (`nodes/pulse-telemetry`): Application Insights over the shared workspace, an OTLP data collection endpoint and rule, 90-day retention on the OpenTelemetry tables, and one role for the collector's identity. No key is accepted and metrics are not stored yet.

- Add the operations console in development (`nodes/admin`): its resource group, vault and single-replica Container App with its own managed identity, and its state container. Releases own the image and settings.

- Require an explicit clean secret-scan verdict in the Terraform aggregate gate; warning-only scanner success and missing verdicts cannot pass.

- Preserve recovery after a resource block is removed: disable vault/App Configuration automatic purge and recovery, and Log Analytics permanent deletion.
- Restore the five-key platform resource-ID output and define the missing isolated messaging backend/container grant. The seventeenth container is pending separate bootstrap approval and apply; the sixteen deployed containers are preserved.

- Provision the approved Identity development app and SQL database in Central US while preserving the existing East US 2 estate. Delegate runtime activation/configuration to the Identity release process.
- Manage scoped app egress and optional single-IP workstation SQL rules, workforce SQL administration, provider registration and Identity registry/vault grants.
- Preserve the customer application's existing certificate while adopting the new public runtime key; keep private certificate material outside Terraform.

- Adopt the existing development estate and linked workforce/customer identities with exact IDs, protected Azure state, runtime field ownership and explicit provider exceptions. Preserve app data, credentials, access and service names.
- Extend the backend to sixteen isolated containers; verify scratch recovery and remote state migration. New Identity hosting/SQL/network deployments remain separate.
- Add directory providers and complete mocked validation/ownership coverage; retire the duplicate Pulse access composition.


### Initial bootstrap source (superseded by adoption above)

- Initially added seven private state containers and an optional single-IP SQL maintenance rule, absent by default. The bootstrap was subsequently applied and expanded to sixteen containers; the initial local-state review helper was retired after migration.

### Terraform source migration

- Replace active Bicep content/dispatcher with 18 pinned AzureRM modules and nine
  independent development state roots, backend-disabled mocked validation and
  reviewed adoption/state guidance. No live operation or state adoption enabled.
- Preserve Pulse CD ownership, existing grants, Identity Linux B1/stopped bootstrap,
  dedicated VNet/Microsoft.Sql endpoint, shared SQL server/separate Basic database,
  and all SQL executor/access/deployment holds from unmerged reference PRs.
- Retire legacy provision/maintenance toggles and staging/prod compositions;
  explicit source/approval migration is required before operational use.

The following Bicep entries are historical and describe superseded source behavior.


### Changed

- Pulse's default IaC path now references its existing Container App and manages
  RBAC without replaying CD-owned images or traffic. Removed the historical
  image from the checked-in parameter file; explicit `appUpdate` inputs replace
  image-only inputs for approved
  initialization/maintenance. `bootstrap=true` remains available only for a new
  app, with a deterministic named bootstrap revision and pinned traffic.
- Added fail-closed `manage-app`, `app-image` and `traffic-revision` dispatch
  validation, offline compiled-template regression tests, and migration/rollback
  instructions. The earlier two-pass instructions below describe the original
  implementation; current procedures are in `nodes/pulse/README.md`.
- Pin the Infrastructure lint/deploy Bicep compiler to v0.48.1 and exercise
  Azure CLI 2.91.0's real offline `.bicepparam` override processing in CI, including
  exact object transport and rejected invalid maintenance inputs.
- The shared Container App module accepts explicit traffic and revision suffixes
  while retaining its legacy defaults for other consumers.

### Added

- **System-MI bootstrap pass for `nodes/pulse`** (ADR-0077): a `bootstrap` param
  that breaks the system-assigned-MI Container App deadlock — a fresh app that
  pulls a private image + resolves Key Vault secret refs can't deploy in one ARM
  pass (the first revision needs AcrPull/KV RBAC, which needs the MI, which needs
  the app, which blocks on the revision → `Operation expired`). `bootstrap=true`
  runs a **public placeholder image** (`mcr.microsoft.com/azuredocs/aci-helloworld`,
  port 80) with no registry/secret wiring so the first revision is healthy with
  zero RBAC, while STILL creating the role assignments; a second pass
  (`bootstrap=false`, default) flips to the real private image + secrets. Wired
  through `deploy.yml`'s new `bootstrap` toggle → the Actions
  `job-deploy-bicep.yml` `additional-parameters` passthrough (no duplicate param
  file). `nodes/pulse/README.md` documents the two-pass from-scratch procedure.
- **First Node leaf template — `nodes/pulse`** (ADR-0077): provisions the
  HoneyDrunk.Pulse observability collector Container App (`ca-hd-pulse-<env>`)
  into `rg-hd-pulse-<env>`, joined to the **shared** Container Apps Environment
  (`cae-hd-<env>`) in `rg-hd-platform-<env>`. Consumes the shared foundation
  (`cae`, `acrhdshared<env>`, `appcs-hd-shared-<env>`) and the Node's
  `kv-hd-pulse-<env>` by `existing` reference — no hand-pasted ARM IDs — and
  creates only what the Node owns: the app + the RBAC its system-assigned
  identity needs (AcrPull + App Configuration Data Reader cross-RG into the
  platform RG; Key Vault Secrets User resource-scoped on the in-RG vault). Secret
  material is surfaced as Key Vault references by URI (D7 / invariant 91); the
  vault's secret *values* and App Configuration key-values are not IaC. The app's
  `image` is param-owned (Pulse has no CD image-promotion step yet). Per-env
  `nodes/pulse/parameters.dev.bicepparam` + `nodes/pulse/README.md` (documents the
  immutable-environment delete-and-recreate migration and the image-ownership
  boundary). This is the Pulse half of the CAE migration off the orphaned
  `cae-hd-dev` in `rg-hd-notify-dev`.
- **`modules/identity/roleAssignment.bicep`**: a generic, idempotent,
  RG-scoped `Microsoft.Authorization/roleAssignments` module. Deploy it with a
  `scope: resourceGroup('rg-...')` to grant a Node's Container App identity access
  to shared resources in a *different* RG. Deterministic `guid()` name (re-deploy
  safe); `principalType` set explicitly to tolerate a freshly-created MI.
- Platform shared-foundation layer + deploy caller (ADR-0077 packet 14):
  `platform/main.bicep` composes the per-env shared foundation into
  `rg-hd-platform-{env}` — Log Analytics (`log-hd-shared-{env}`,
  `Microsoft.OperationalInsights/workspaces@2025-07-01`, `PerGB2018`), the
  Container Apps Environment (`cae-hd-{env}`,
  `Microsoft.App/managedEnvironments@2025-07-01`), the container-image ACR
  (`acrhdshared{env}`, `Microsoft.ContainerRegistry/registries@2025-11-01`,
  `adminUserEnabled: false`, invariant 35), and the shared Service Bus
  (`sb-hd-shared-{env}`, reusing the packet-13 `serviceBusNamespace.bicep` with
  `service: 'shared'`) — and **exports their resource IDs**
  (`logAnalyticsWorkspaceId`, `containerAppEnvironmentId`, `containerRegistryId`,
  `containerRegistryLoginServer`, `serviceBusNamespaceId`) as the canonical
  reference for per-Node leaf templates (closes the hand-pasted-ARM-ID gap).
  Three new platform modules — `observability/logAnalyticsWorkspace.bicep`,
  `compute/containerAppEnvironment.bicep`, `data/containerRegistry.bicep`. The
  Container Apps Environment routes logs via the `azure-monitor` destination +
  a child `Microsoft.Insights/diagnosticSettings@2021-05-01-preview` referencing
  the workspace by ID — NO Log Analytics `sharedKey` in the template (D7). Per-env
  `platform/parameters.{dev,staging,prod}.bicepparam`, tagged
  `hd:node=honeydrunk-infrastructure` / `hd:cost-center=core-infra`. Existing
  `dev` resources grandfather via `what-if` no-op import (D6). Adds
  `.github/workflows/deploy.yml` — the `workflow_dispatch` caller that resolves
  template/params/RG by `target` (`platform`|`node`) + `env` and invokes the
  Actions `job-deploy-bicep.yml@main` behind the ADR-0033 environment approval
  gate (OIDC creds from repo/org vars). `platform/README.md` documents the
  shared-foundation resources, the `rg-hd-platform-{env}` /
  `rg-hd-platform-shared` RG model, the D6 grandfather/import posture, and the
  exported-ID convention.
- First per-concern Bicep module set (ADR-0077 packet 13): six reusable modules
  consumed by local relative path (no registry) —
  `compute/containerApp.bicep` (`Microsoft.App/containerApps@2025-07-01`;
  `ca-hd-<service>-<env>`, system-assigned MI, Multiple revision mode,
  consumes the shared Container Apps Environment by ID — invariants 34/36),
  `secrets/keyVault.bicep` (`Microsoft.KeyVault/vaults@2024-11-01`;
  `kv-hd-<service>-<env>`, Azure RBAC, no access policies, `AuditEvent` +
  `AllMetrics` diagnostics to the shared Log Analytics workspace via
  `Microsoft.Insights/diagnosticSettings@2021-05-01-preview` — invariants 17/22),
  `secrets/appConfigurationStore.bicep`
  (`Microsoft.AppConfiguration/configurationStores@2024-06-01`; the single
  shared `appcs-hd-shared-<env>` store per ADR-0005, MI-only / local auth
  disabled, provisioned by `platform/`),
  `data/storageAccount.bicep` (`Microsoft.Storage/storageAccounts@2024-01-01`;
  hyphen-free `sthd<service><env>`, StorageV2, TLS1_2, blob public access off),
  `messaging/serviceBusNamespace.bicep`
  (`Microsoft.ServiceBus/namespaces@2024-01-01`; `sb-hd-<service>-<env>`), and
  `observability/applicationInsights.bicep`
  (`Microsoft.Insights/components@2020-02-02`; workspace-based
  `appi-hd-<service>-<env>`, consumes the shared Log Analytics workspace by ID).
  Each applies the D3 tags/naming conventions (`@maxLength(13)` per invariant 19,
  or `@maxLength(11)` for the hyphen-free storage name) and D7 secret discipline
  (no raw secret params; Vault-URI references). Shared resources
  (`containerAppEnvironmentId`, `logAnalyticsWorkspaceId`) are consumed by ID,
  not created. Concern READMEs (`compute`, `secrets`, `data`, `messaging`,
  `observability`) document params/outputs and local-path reference examples.
- Repo scaffold (ADR-0077 packet 11): `modules/` (seven per-concern subdirectories
  with READMEs), `platform/`, and `nodes/` tree; single root `bicepconfig.json`
  carrying the ADR-0077 D3 naming/tagging + secret-hygiene linter rules across all
  three subtrees; repo `README.md` and this `CHANGELOG.md`; `.honeydrunk-review.yaml`
  (`enabled: true`); `.github/workflows/pr.yml` consuming the
  `HoneyDrunk.Actions` `job-bicep-lint.yml` gate (the Bicep-native `core` check)
  plus `job-secret-scan.yml`; and `.github/workflows/pr-review.yml` (the ADR-0086
  Grid review trigger). Module references are local relative path — no registry,
  no `br:` references.

### Changed

- `modules/compute/containerApp.bicep`: set an **explicit ingress traffic split**
  (`latestRevision: true, weight: 100`) — invariant 36 ("Multiple revision mode
  with explicit traffic splitting"). Matches Azure's implicit default but is now
  declarative, and guarantees a new revision (e.g. the bootstrap→real flip) takes
  100% traffic. Pin an older revision by overriding the weights for a rollback.
- `modules/compute/containerApp.bicep`: extended from the image-only v1 to carry
  a real Node app — added `envVars` (`{name,value}` / `{name,secretRef}`),
  `secrets` (Key Vault references via the system identity), `registries`
  (system-identity image pull), `scaleRules` (KEDA), plus `containerName`,
  `transport`, and `allowInsecure`. All default to backward-compatible values, so
  the existing thin callers are unaffected. Still no raw secret params (D7).
- `platform/main.bicep`: parameterized the container-registry and App Configuration **SKUs** (`containerRegistrySku`, `appConfigurationSku`). The first dev what-if showed the existing `acrhdshareddev` (Basic) and `appcs-hd-shared-dev` (developer) would be *upgraded* to Standard by the module defaults; dev now sets `Basic` / `developer` to match, so the import is a tag-only no-op rather than a SKU change. `modules/secrets/appConfigurationStore.bicep` `sku` `@allowed` widened to `free` / `developer` / `standard` / `premium`.
- `deploy.yml`: added a **`mode` input (`plan` / `apply`, default `plan`)**. `plan` runs a what-if dry run only (nothing applied); `apply` deploys. Passed through to the Actions `job-deploy-bicep.yml` as `what-if-only`, so a first run can be reviewed (confirm existing dev resources show as no-change) before touching anything. **Requires the Actions PR adding `what-if-only` to merge first.**
- `modules/data/storageAccount.bicep`: set `allowSharedKeyAccess: false` — account-key/shared-key auth disabled, Entra (Managed Identity) + RBAC only, matching the no-local-auth posture (KV RBAC-only, App Config `disableLocalAuth`).
