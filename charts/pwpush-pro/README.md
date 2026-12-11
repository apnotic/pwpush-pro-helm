# pwpush-pro

Password Pusher Pro Helm chart for Kubernetes.

See the [repository README](../../README.md) for full documentation, quick start guides, and configuration reference.

## Large file uploads

The chart defaults Thruster `HTTP_READ_TIMEOUT` / `HTTP_WRITE_TIMEOUT` to **900** seconds and `MAX_REQUEST_BODY` to **4294967296** (4 GiB), and documents ingress-nginx annotations for unlimited body size, disabled request buffering, and 900s proxy timeouts. Set `uploads.maxRequestBody` to `0` for unlimited. See the repository README [Large file uploads](../../README.md#large-file-uploads) section for Traefik, AWS ALB, GKE, Azure Application Gateway, Cloudflare's 100MB cap, `/tmp` ephemeral-storage, and PVC sizing.

The app image tag defaults to Chart.yaml `appVersion` (`image.tag: ""`). Pin `image.tag` to override.

## Installing the Chart

```bash
helm install my-push pwpush-pro/pwpush-pro --set license.key=YOUR_LICENSE_KEY --set license.region=YOUR_REGION --set imagePullSecrets[0].name=regcred
```

## Values Files

- `values.yaml` -- Starter Edition defaults
- `values-advanced.yaml` -- Advanced Edition overrides
- `values-enterprise.yaml` -- Enterprise Edition overrides (PostgreSQL, HA)

Starter and Advanced (SQLite) default to Deployment `strategy.type: Recreate` (`rollingUpdate: null` so upgrades from 0.2.2 and earlier succeed). Enterprise (PostgreSQL) keeps RollingUpdate. Override with `strategy.type`.

`license.region` is required on install; upgrades warn in NOTES. External PostgreSQL requires `database.password` or `database.existingSecretName` on install.

Enterprise's bundled database is Postgres 17 (`docker.io/bitnamilegacy/postgresql:17.6.0-debian-12-r4`). Those images are frozen; production should use an external or managed PostgreSQL. Bundled installs require `postgresql.auth.existingSecret` (the chart fails on install if it is empty; upgrades warn in NOTES instead). If you set `database.existingSecretName`, set `postgresql.auth.existingSecret` to the same name. See the repository README [Database (Enterprise)](../../README.md#database-enterprise) section.
