# GPO Apps Helm charts

Public Helm repository for the GPO Apps stack.

```bash
helm repo add gpo-apps https://prolifel.github.io/gpo-helm-chart
helm repo update
helm install gpo-apps gpo-apps/gpo-apps --namespace gpo-apps --create-namespace \
  --set image.tag=v0.6.0 \
  --set db.auth.password='<strong-password>'
```

## Charts

| Chart | Description |
| --- | --- |
| [`gpo-apps`](charts/gpo-apps) | Go API Deployment, nginx SPA Deployment, PostgreSQL StatefulSet (1 replica) |

Chart documentation, values and secret handling: [`charts/gpo-apps/README.md`](charts/gpo-apps/README.md).

## Images

Application images come from `registry.example.com/gpo-apps` and are tagged with
the git tag of the app repository (`v0.6.0`, ...). Override with
`--set image.registry=... --set image.namespace=... --set image.tag=...`.

## Release process

Every push to `main` that touches `charts/**` packages the chart and publishes it
to the `gh-pages` branch, which GitHub Pages serves as this Helm repository.
Bump `version` in `charts/gpo-apps/Chart.yaml` to publish a new chart release.
