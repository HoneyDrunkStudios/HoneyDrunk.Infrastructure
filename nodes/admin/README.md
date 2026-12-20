# nodes/admin

The hosted development copy of the private operations console, HoneyDrunk.Admin: `rg-hd-admin-dev`, the vault `kv-hd-admin-dev` and the Container App `ca-hd-admin-dev` in the shared environment `cae-hd-dev`.

| Concern | Choice |
| --- | --- |
| Reach | HTTPS from the internet. The app itself refuses every page, file and call before workforce sign-in; Azure adds no second gate |
| Replicas | Exactly one. Sessions live in the process, so a restart signs the operator out |
| Identity | `id-hd-admin-dev`, user-assigned. It pulls from the shared registry and reads its own vault. The workforce app registration trusts it through a federated credential, so there is no client secret; Entra accepts only a user-assigned identity there, which is why it is not system-assigned |
| Owned by releases | The image, the environment settings and the revision name |
| Backend | Container `tfstate-admin-dev`, key `dev/admin.tfstate` |

The first apply runs a public sample image; the first release replaces it. HoneyDrunk.Admin's operations guide has the release, secret and sign-in steps. Read [state and authentication](../../docs/terraform-state.md) before a plan; keep the backend and variables files outside the repository.
