# gpo-apps Helm chart

Deploys the GPO Apps stack: the Go API, the nginx SPA, and a single-replica
PostgreSQL StatefulSet.

This chart is also published from the public Helm repository
[`prolifel/gpo-helm-chart`](https://github.com/prolifel/gpo-helm-chart):

```bash
helm repo add gpo-apps https://prolifel.github.io/gpo-helm-chart
helm install gpo-apps gpo-apps/gpo-apps -n gpo-apps --create-namespace
```

CI in the app repository syncs this directory there on every git tag. `version`
and `appVersion` must equal the tag (without the leading `v`); the pipeline
fails the tag build otherwise.

## Releasing

1. Bump `version` and `appVersion` here to the release version (e.g. `0.6.1`).
2. Commit and push, then tag the app repo `v0.6.1` and push the tag.
3. CI builds the images with that tag and copies this chart to
   `prolifel/gpo-helm-chart`, which publishes it to GitHub Pages.

| Component | Kind | Replicas | Notes |
| --- | --- | --- | --- |
| `gpo-api` | Deployment + PVC | `api.replicas` (1) | read-only root fs, `GPOAPPS_HOME=/data` |
| `gpo-web` | Deployment + ConfigMap | `web.replicas` (2) | nginx proxies `/api` to the API Service |
| PostgreSQL | StatefulSet + headless Service | **1 (fixed)** | `volumeClaimTemplates`, no replication |

## Prerequisites

- A Kubernetes cluster and Helm 3.8+.
- Network access from the cluster to the image registry.
- The API image applies `migrations/001_init.sql` on startup, so no migration
  hook is required.

## Install

```bash
helm upgrade --install gpo-apps ./deploy/helm/gpo-apps \
  --namespace gpo-apps --create-namespace \
  --set image.registry=cr.prolifel.com \
  --set image.namespace=gpo-apps \
  --set image.tag=v1.0.0 \
  --set db.auth.password='<strong-password>'
```

`image.tag` is the git tag CI built the images from (`.github/workflows/ci.yml`
pushes `gpo-api`/`gpo-web` tagged with the git tag; there is no `latest`). When
empty it falls back to `v<Chart appVersion>`.

Open the UI by port-forwarding the web Service:

```bash
kubectl -n gpo-apps port-forward svc/gpo-apps-web 8080:80
# http://127.0.0.1:8080
```

## Secrets

The database password is generated into a Secret. To keep it out of
`values.yaml`, create it yourself and point the chart at it:

```bash
kubectl -n gpo-apps create secret generic gpo-db \
  --from-literal=password='<strong-password>'
helm upgrade --install gpo-apps ./deploy/helm/gpo-apps \
  --set db.auth.existingSecret=gpo-db
```

Application secrets (`GPOAPPS_S1_API_TOKEN`, `GPOAPPS_ENTRA_CLIENT_SECRET`)
are injected with `api.extraEnvFrom`:

```bash
kubectl -n gpo-apps create secret generic gpo-apps-secrets \
  --from-literal=GPOAPPS_S1_API_TOKEN='...' \
  --from-literal=GPOAPPS_ENTRA_CLIENT_SECRET='...'
helm upgrade --install gpo-apps ./deploy/helm/gpo-apps \
  --set api.extraEnvFrom[0].secretRef.name=gpo-apps-secrets
```

## First admin

Login is LDAP/AD only by default. To create an initial local admin, run the
bootstrap command against the running API pod:

```bash
kubectl -n gpo-apps exec deploy/gpo-apps-api -- \
  /app/gpo-api --bootstrap-admin admin --bootstrap-password '<password>'
```

## Upgrades and data

- Bumping `image.tag` rolls the API and web Deployments.
- The API PVC keeps uploads/staging; the StatefulSet PVC
  (`data-gpo-apps-db-0`) keeps the database. `helm uninstall` does **not**
  delete either PVC; delete them explicitly to discard data.
- Back up PostgreSQL before upgrades (`pg_dump`).
- The password is embedded in the API DSN, so keep it URL-safe (letters/digits)
  or supply it through `db.auth.existingSecret`.
- Changing `db.auth.password` after the first install updates the Secret used by
  the API but **not** the password already stored in PostgreSQL. Change it in
  both places (`ALTER ROLE`) or keep the Secret stable.

## Linting

```bash
helm lint deploy/helm/gpo-apps
helm template gpo-apps deploy/helm/gpo-apps
```

CI (`.github/workflows/ci.yml`) lints, templates, and packages this chart on
every push and pull request.
