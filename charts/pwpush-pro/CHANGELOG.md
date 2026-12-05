# Changelog

Release notes for the `pwpush-pro` Helm chart. chart-releaser copies this file into each GitHub Release body (entire file, latest version first).

## 0.2.4

Chart fixes and guards for self-hosted Pro. `appVersion` remains **1.11.0**. Existing installs keep working on `helm upgrade`; new strictness fails only on fresh install.

### Added

- Bundled PostgreSQL: fail on install unless `postgresql.auth.existingSecret` is set so the app and Bitnami share the same password; upgrades warn in NOTES instead (#14).
- SQLite (Starter/Advanced): Deployment `strategy.type: Recreate` so upgrades do not hang on the ReadWriteOnce volume or run migrations while the old pod is still live (#15).
- `database.existingSecretName` now mounts that Secret into the app (`envFrom`). Required keys: `DB_PASSWORD`, `DATABASE_URL`, `CACHE_DATABASE_URL`, `CABLE_DATABASE_URL`, `QUEUE_DATABASE_URL`, `BLAZER_DATABASE_URL`. Unset behaviour is unchanged. For bundled Postgres, set `postgresql.auth.existingSecret` to the same name and include `password` and `postgres-password`.
- `license.region` is required on install (`--set license.region=YOUR_REGION`). Upgrades warn in NOTES and keep working.
- External PostgreSQL: fail on install if neither `database.password` nor `database.existingSecretName` is set. Upgrades reuse `DB_PASSWORD` from the existing Secret via lookup when present, and warn in NOTES.

### Changed

- README: self-hosted Pro intro (no Beta badge); install examples set `license.region`; documented Recreate and the bundled Postgres guard (#16).
- SQLite Recreate sets `rollingUpdate: null` so upgrades from 0.2.2 and earlier do not fail with `spec.strategy.rollingUpdate: Forbidden`.
- Argo CD examples pin `targetRevision: 0.2.4`.

### Upgrading

```bash
helm repo update
helm upgrade <release> pwpush-pro/pwpush-pro --version 0.2.4
```

Set `license.region` if you have not already. Existing releases upgrade without it; NOTES warns until it is set. Starter/Advanced SQLite upgrades replace the pod (brief downtime); data stays on the PVC.

## 0.2.3

Default the app image tag to Chart.yaml `appVersion` so `helm upgrade` rolls out new releases.

### Changed

- `image.tag` now defaults to `""`. The Deployment already uses `{{ .Values.image.tag | default .Chart.AppVersion }}`, so an empty tag follows `appVersion`. Previously `tag: latest` with `pullPolicy: IfNotPresent` left the pod spec unchanged on upgrade, so nodes kept the cached image.
- `appVersion` set to `1.11.0` (latest published Self Hosted Pro). Registry tags omit the git `v` prefix (`registry.apnotic.com/pwpush-pro:1.11.0`).
- Users can still pin `image.tag` explicitly.

### Upgrading

```bash
helm repo update
helm upgrade <release> pwpush-pro/pwpush-pro --version 0.2.3
```

If you previously set `image.tag: latest` (or `--set image.tag=latest`), remove it so the chart follows `appVersion`, or pin a version. Combined with `pullPolicy: IfNotPresent`, `latest` will not pick up new images.

## 0.2.2

Fix the bundled PostgreSQL image so Enterprise installs pull Postgres 17.

### Changed

- Pin the bundled database to `docker.io/bitnamilegacy/postgresql:17.6.0-debian-12-r4` (Postgres 17, matching self-hosted Pro's `postgres:17-alpine`). Bitnami removed free versioned tags from `docker.io/bitnami/*`, and `values-enterprise.yaml` previously set `17-alpine`, which exists only on the official `postgres` image.
- Keep the Bitnami postgresql subchart on the 16.x line (`16.7.27`, appVersion 17.6.0). Dependabot ignores semver-major updates for `postgresql` so it will not jump to the 18.x / Postgres 18 chart.
- bitnamilegacy images are frozen and receive no updates. Production should use an external or managed PostgreSQL (`postgresql.enabled: false` plus `database.host`; see `examples/enterprise-external-db.yaml`).

### Upgrading

```bash
helm repo update
helm upgrade <release> pwpush-pro/pwpush-pro --version 0.2.2
```

Enterprise installs that failed to pull `17-alpine` can upgrade in place; the new image starts Postgres 17 on the existing volume. Production should still use an external or managed PostgreSQL.

## 0.2.1

Match the Pro image's 1 GiB Thruster request-body cap.

### Added

- `uploads.maxRequestBody` value, default `1073741824` (1 GiB). Sets Thruster's `MAX_REQUEST_BODY`. Injected only when set (`""` uses the image default). `0` restores unlimited. `extraEnv` still takes precedence.

### Upgrading

```bash
helm repo update
helm upgrade <release> pwpush-pro/pwpush-pro --version 0.2.1
```

Existing deploys that need an unlimited body must set `uploads.maxRequestBody: 0` (or `extraEnv.MAX_REQUEST_BODY: "0"`).

## 0.2.0

Large file upload support.

### Added

- `uploads.httpReadTimeout` and `uploads.httpWriteTimeout` values, both defaulting to `900` (15 minutes). They set Thruster's `HTTP_READ_TIMEOUT` and `HTTP_WRITE_TIMEOUT`. Set either to `""` to use the image default. `extraEnv` still takes precedence.
- ingress-nginx large-upload annotations documented in `values.yaml` and used in the examples: `proxy-body-size: "0"`, `proxy-request-buffering: "off"`, `proxy-read-timeout` and `proxy-send-timeout` set to `"900"`.
- README section "Large file uploads".
- Follow-up in **0.2.1**: `uploads.maxRequestBody` default `1073741824` (1 GiB) to match the Pro image, alongside the 900s timeouts. Set to `0` for unlimited.

### Changed

- The kustomize example no longer limits the request body to `50m`.

### Upgrading

```bash
helm repo update
helm upgrade <release> pwpush-pro/pwpush-pro --version 0.2.0
```

If you use your own Ingress or load balancer, raise its body size limit and timeouts to match.

**Full changes:** https://github.com/apnotic/pwpush-pro-helm/pull/4

## 0.1.1

- Always pass `LICENSE_REGION` into the container and mark `license.region` as required.
- Pin GitHub Action SHAs, harden the connection test pod, and add Helm lint/template CI.

## 0.1.0

Initial Helm chart for Password Pusher Pro Self-Hosted: one chart for Starter, Advanced, and Enterprise, with auto-generated encryption secrets and a conditional Bitnami PostgreSQL subchart.
