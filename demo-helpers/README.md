# demo-helpers

Tiny artefacts that exist solely to make a query return rows on-camera. Nothing
here is part of the KQL query pack — it's just the "press this button to populate
the dashboard" pile.

## `failed-deployment.json` — populate `activity/02-failed-deployments.kql`

An ARM template that ships an invalid storage account name (uppercase letters,
underscores, and too long — violates three rules at once). Azure rejects it
instantly at validation, which writes a `Microsoft.Resources/deployments/write`
event with `ActivityStatusValue = "Failed"` — exactly what the query filters on.

### Run it

From the repo root, with `rg-kqldemo` already deployed:

```bash
az deployment group create \
  -g rg-kqldemo \
  -f demo-helpers/failed-deployment.json \
  -n fail-demo-$(date +%s) \
  --only-show-errors
```

The `$(date +%s)` suffix gives each run a unique deployment name so you can
fire it multiple times and get multiple rows. Run it 2–3 times before recording
so the query has a non-trivial table to display.

### Why this template specifically

Two failure modes were considered:

1. **Validation failure (this one).** ARM rejects the request before any
   resource provisioning starts. Result is instant (<1s) and 100% reliable.
   Shows up in the portal under *Deployments* as `Failed` with a
   `ValidationError` substatus.
2. **Provisioning failure** (e.g. a VM with a non-existent SKU). Gets past
   validation, then fails ~30s later during provisioning. Looks more "real"
   in the portal but is slower and exposes you to ingestion lag on the day.

For on-camera reliability the validation-failure variant wins. If you want
the provisioning-failure variant for a specific shot, swap in a VM resource
with `"vmSize": "Standard_NOPE_v9000"` and an otherwise-empty
`properties` block.

### Ingestion latency

`AzureActivity` typically lags a couple of minutes. Run the helper ~5 minutes
before you plan to demo the query and you'll have rows.
