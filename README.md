# demo-kql-queries

High-value KQL queries every cloud engineer should steal — the companion repo for the
[Lindbergtech](https://www.youtube.com/@carlaltinlindberg) video of the same name.

These are **ad-hoc investigation queries**: paste them into the Azure portal and get an
answer. They are *not* alert rules (that is a separate topic). The `terraform/` directory
spins up a small, cheap environment so the Logs-based queries return real rows out of the box.

## Two places queries run

KQL shows up in two Azure surfaces, and a query is written for exactly one of them:

| Surface | What it queries | Where to run it |
| --- | --- | --- |
| **Logs** (Log Analytics) | Ingested telemetry — `AzureActivity`, `Perf`, `Heartbeat`, `Usage`, `SigninLogs`, `AZFW*`. Has ingestion latency (seconds to hours). | Azure portal → **Log Analytics workspace → Logs**, scoped to the workspace. |
| **Azure Resource Graph (ARG)** | Live control-plane resource config — no agents, no diagnostics, no latency. | Azure portal → **Resource Graph Explorer**, or `az graph query -q "<query>"` (needs `az extension add --name resource-graph`). |

Every `.kql` file starts with a header comment telling you which surface it targets, what it
answers, its source table, and its prerequisite. **Read the header before running.**

## Query index

`[Logs]` = run in Log Analytics. `[ARG]` = run in Resource Graph Explorer.
**document-only** = the query is correct and useful but this repo does **not** provision its
prerequisite (cost or tenant-scope reasons); deploy it yourself if you want rows.

### `cost/` — what is this workspace costing me  ·  `[Logs]`
| Query | Answers | Source |
| --- | --- | --- |
| `01-top-billable-tables.kql` | Top billable tables by GB (30d) | `Usage` |
| `02-billable-ingestion-by-resource.kql` | Billable ingestion grouped by source resource | `union * / _BilledSize` |

### `activity/` — who did what  ·  `[Logs]`
| Query | Answers | Source |
| --- | --- | --- |
| `01-who-changed-what.kql` | Write/admin operations by caller | `AzureActivity` |
| `02-failed-deployments.kql` | Failed ARM deployments | `AzureActivity` |
| `03-vm-power-timeline.kql` | VM start/restart/deallocate history | `AzureActivity` |

> `02-failed-deployments.kql` is empty in a clean stack. To populate it, run the
> deliberately-broken ARM template under [`demo-helpers/`](demo-helpers/) — it fails
> validation instantly and writes the `Failed` activity event the query filters on.
>
> RBAC role-assignment changes used to live here, but the v2 `AzureActivity` schema drops
> the request body, so the *target* principal can't be recovered. The replacement lives in
> `governance/04-role-assignments.kql` (ARG), which natively carries the target principal.

### `vm-health/` — are my machines healthy  ·  `[Logs]`
| Query | Answers | Source |
| --- | --- | --- |
| `01-silent-machines-heartbeat.kql` | VMs with no heartbeat in the last hour | `Heartbeat` |
| `02-top-cpu-memory.kql` | Hottest VMs by CPU / memory | `Perf` |
| `03-low-disk-space.kql` | Logical disks by free space | `Perf` |

### `governance/` — what is misconfigured  ·  `[ARG]`
| Query | Answers | Source |
| --- | --- | --- |
| `01-nsg-open-to-internet.kql` | NSGs allowing 22/3389 from `0.0.0.0/0` | `resources` |
| `02-public-ip-exposure.kql` | Public IPs and what each is attached to | `resources` |
| `03-missing-required-tags.kql` | Resources missing required tags | `resources` |
| `04-role-assignments.kql` | RBAC role assignments — who has what role, where | `authorizationresources` |

### `identity/` — sign-in security & directory audit  ·  `[Logs]` · **document-only**
| Query | Answers | Source |
| --- | --- | --- |
| `01-failed-signins.kql` | Failed sign-ins by user + IP (spray / brute-force signal) | `SigninLogs` |
| `02-risky-signins.kql` | Risky sign-ins + Conditional Access blocks | `SigninLogs` |
| `03-entra-role-changes.kql` | Entra directory role grants / removals (target + actor) | `AuditLogs` |
| `04-app-consent-grants.kql` | OAuth app consent grants (illicit-consent phishing signal) | `AuditLogs` |

> Every query in this section needs an **Entra ID tenant** diagnostic setting routing
> `SignInLogs` and `AuditLogs` to this workspace (Entra ID → Diagnostic settings → check both →
> this workspace). That is a one-time manual step in the portal — the resource lives at tenant
> scope, so it isn't part of this repo's subscription-scoped Terraform, but enabling it once
> unlocks every query here.

### `firewall/` — Azure Firewall traffic  ·  `[Logs]` · **document-only**
| Query | Answers | Source |
| --- | --- | --- |
| `01-denied-network-flows.kql` | Top denied network-rule flows | `AZFWNetworkRule` |
| `02-app-rule-hits.kql` | Application-rule hits / blocked FQDNs | `AZFWApplicationRule` |
| `03-threat-intel-hits.kql` | Threat-intelligence matches | `AZFWThreatIntel` |

> An Azure Firewall has a standing cost and the `AZFW*` tables only fill once traffic hits its
> rules. The full Terraform (Basic SKU) is in `terraform/firewall.tf` but **commented out** —
> opt in if you want it. See that file's header for the steps.

## Deploying the demo environment

Provisions the lean stack: a Log Analytics workspace, a subscription Activity-log diagnostic
setting, one small Linux VM (Azure Monitor Agent + a Data Collection Rule for Perf/Heartbeat),
and a couple of deliberately-misconfigured sample resources for the ARG queries. **All resources
use the AzAPI Terraform provider** — no `azurerm`.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # then edit it

az login
terraform init
terraform plan
terraform apply
```

`terraform.tfvars` needs your `subscription_id` and an `admin_ssh_public_key`. The VM has **no
public IP** (the agent only needs outbound), so nothing here is internet-reachable except the
intentionally-unattached demo public IP.

### Ingestion latency — when rows appear
- **ARG queries (`governance/`)**: immediately.
- **`activity/`**: minutes — `terraform apply` itself generates the Activity events.
- **`vm-health/`**: ~5–15 min after the VM boots and the agent connects.
- **`cost/`**: the `Usage` table lags; expect it to be empty for roughly the first day.

### Cost and teardown
The stack is intentionally cheap (one B-series VM + a workspace ingesting a trickle of data).
Tear it all down with:

```bash
terraform destroy
# or: az group delete -n rg-kqldemo
```

## Layout

```
cost/  activity/  vm-health/  governance/  identity/  firewall/   # .kql, grouped by theme
terraform/                                                        # AzAPI-only environment
demo-helpers/                                                     # triggers to populate queries on-camera
```
