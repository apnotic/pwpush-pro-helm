# Password Pusher Pro - Helm Charts

Helm chart for deploying self-hosted Password Pusher Pro on Kubernetes.

Chart version **0.2.4**, `appVersion` **1.11.0**. `image.tag` is empty by default and follows `appVersion` (for example `registry.apnotic.com/pwpush-pro:1.11.0`). Pin `image.tag` to override.

## Prerequisites

- Kubernetes 1.24+
- Helm 3.x
- Access to `registry.apnotic.com` (requires a Password Pusher Pro license)

## Quick Start

### 1. Add the Helm Repository

```bash
helm repo add pwpush-pro https://apnotic.github.io/pwpush-pro-helm
helm repo update
```

### 2. Create Image Pull Secret

Password Pusher Pro images are hosted on a private registry. Create a pull secret in your namespace:

```bash
kubectl create secret docker-registry regcred \
  --docker-server=registry.apnotic.com \
  --docker-username=YOUR_USERNAME \
  --docker-password=YOUR_PASSWORD
```

### 3. Download Values File (Advanced/Enterprise only)

```bash
# For Advanced
curl -O https://raw.githubusercontent.com/apnotic/pwpush-pro-helm/main/charts/pwpush-pro/values-advanced.yaml

# For Enterprise
curl -O https://raw.githubusercontent.com/apnotic/pwpush-pro-helm/main/charts/pwpush-pro/values-enterprise.yaml
```

### 4. Install

**Starter Edition:**

```bash
helm install my-push pwpush-pro/pwpush-pro \
  --set license.key=YOUR_LICENSE_KEY \
  --set license.region=YOUR_REGION \
  --set imagePullSecrets[0].name=regcred
```

**Advanced Edition:**

```bash
helm install my-push pwpush-pro/pwpush-pro \
  -f values-advanced.yaml \
  --set license.key=YOUR_LICENSE_KEY \
  --set license.region=YOUR_REGION \
  --set imagePullSecrets[0].name=regcred
```

**Enterprise Edition:**

```bash
helm install my-push pwpush-pro/pwpush-pro \
  -f values-enterprise.yaml \
  --set license.key=YOUR_LICENSE_KEY \
  --set license.region=YOUR_REGION \
  --set imagePullSecrets[0].name=regcred \
  --set postgresql.auth.existingSecret=my-push-pwpush-pro
```

Note: The `postgresql.auth.existingSecret` value follows the pattern `<release-name>-pwpush-pro`. Replace `my-push` with your chosen release name.

## GitOps / Argo CD

For GitOps deployments with Argo CD, see the dedicated [Argo CD Guide](ARGOCD.md). The chart is fully compatible with Argo CD, but requires special handling for encryption secrets to prevent key regeneration on every sync.

Quick reference for Argo CD:
```yaml
spec:
  source:
    helm:
      values: |
        secrets:
          existingSecretName: pwpush-pro-secrets  # Pre-create this secret
```

## Advanced Customization with Kustomize

For customizations beyond what Helm values expose (adding labels, annotations, sidecars, network policies), use Kustomize with the Helm chart. See the [Kustomize Guide](KUSTOMIZE.md) and [examples/kustomize/](examples/kustomize/).

Common Kustomize use cases:
- Adding organizational labels for cost allocation
- Injecting monitoring sidecars (Datadog, New Relic)
- Adding network policies for pod-to-pod communication control
- Security hardening patches

## Editions

| Feature | Starter | Advanced | Enterprise |
|---------|---------|----------|------------|
| Database | SQLite | SQLite | PostgreSQL |
| SSO | - | Google, Microsoft | Google, Microsoft, Okta, Auth0, NetScaler |
| Storage | Disk | Disk, S3, GCS, Azure | Disk, S3, GCS, Azure, MinIO, R2, and more |
| Scaling | Single replica | Single replica | Multi-replica with HPA |
| Image | `registry.apnotic.com/pwpush-pro` | `registry.apnotic.com/pwpush-pro-advanced` | `registry.apnotic.com/pwpush-pro-enterprise` |

## Configuration

### Common Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `license.key` | Password Pusher Pro license key (required on install) | `""` |
| `license.region` | License region (required on install; upgrades warn in NOTES if unset) | `""` |
| `image.repository` | Container image repository | `registry.apnotic.com/pwpush-pro` |
| `image.tag` | Container image tag. Empty follows Chart.yaml `appVersion` (`1.11.0`). Pin a version to override. | `""` (`appVersion`) |
| `image.pullPolicy` | Image pull policy | `IfNotPresent` |
| `imagePullSecrets` | Image pull secrets for private registry | `[]` |
| `replicaCount` | Number of pod replicas | `1` |
| `strategy` | Deployment update strategy. Empty: Recreate for SQLite, RollingUpdate for PostgreSQL. Set `strategy.type` to override | `{}` |
| `resources` | CPU/memory resource requests and limits | `{}` |

Starter default is no resource requests. Example:

```yaml
resources:
  requests:
    cpu: 100m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi
```

Advanced and Enterprise values files set their own requests and limits.

### Storage

| Parameter | Description | Default |
|-----------|-------------|---------|
| `storage.size` | Persistent volume size | `5Gi` |
| `storage.storageClassName` | Storage class name | `""` |
| `storage.accessModes` | PVC access modes | `[ReadWriteOnce]` |

The chart always creates a PVC, mounts it at `/opt/PasswordPusher/storage`, and retains it on uninstall (`helm.sh/resource-policy: keep`). Enterprise values use `ReadWriteMany` and `10Gi`.

### Ingress

| Parameter | Description | Default |
|-----------|-------------|---------|
| `ingress.enabled` | Enable Ingress | `false` |
| `ingress.className` | Ingress class name | `""` |
| `ingress.annotations` | Ingress annotations | `{}` |
| `ingress.hosts` | Ingress host rules | `[]` |
| `ingress.tls` | Ingress TLS configuration | `[]` |

ingress-nginx defaults cap request bodies at **1MB**. Copy the large-upload annotations from `values.yaml` (or see [Large file uploads](#large-file-uploads)) when you enable Ingress.

### SQLite (Starter / Advanced)

Default `database.type` is `sqlite`. Upgrades use `strategy.type: Recreate` so the old pod is stopped before the new one starts (avoids hanging on the ReadWriteOnce volume or running migrations while the old pod is still live). That means a brief downtime on upgrade. SQLite files stay on the existing PVC. The chart sets `rollingUpdate: null` with Recreate so upgrades from 0.2.2 and earlier (which used RollingUpdate) succeed. Override with `strategy.type` (for example `--set strategy.type=RollingUpdate`).

### Database (Enterprise)

Enterprise uses PostgreSQL: the bundled Bitnami subchart (`postgresql.enabled: true`) or an external/managed server (`postgresql.enabled: false` plus `database.host`).

| Parameter | Description | Default |
|-----------|-------------|---------|
| `database.type` | Database type (`sqlite` or `postgresql`) | `sqlite` |
| `database.host` | External PostgreSQL host. Required when `database.type=postgresql` and `postgresql.enabled=false` | `""` |
| `database.port` | PostgreSQL port | `5432` |
| `database.name` | Database name | `pwpush-pro` |
| `database.user` | Database user | `pwpush-pro` |
| `database.password` | Database password. Bundled Postgres: auto-generated if empty. External Postgres: required on install unless `database.existingSecretName` is set | `""` |
| `database.existingSecretName` | Existing Secret the app reads for DB credentials (`envFrom`). Unset: credentials stay in the chart-managed Secret. For bundled Postgres, also set `postgresql.auth.existingSecret` to the same name | `""` |
| `postgresql.enabled` | Deploy bundled PostgreSQL subchart | `false` |
| `postgresql.auth.existingSecret` | Secret shared by the app and bundled Postgres (`password` and `postgres-password` keys). Required on install when `postgresql.enabled` is true; upgrades warn in NOTES instead of failing | `""` |
| `postgresql.image.registry` | Bundled PostgreSQL image registry | `docker.io` |
| `postgresql.image.repository` | Bundled PostgreSQL image repository | `bitnamilegacy/postgresql` |
| `postgresql.image.tag` | Bundled PostgreSQL image tag (Postgres 17) | `17.6.0-debian-12-r4` |

The bundled database is **Postgres 17** via frozen [bitnamilegacy](https://hub.docker.com/r/bitnamilegacy/postgresql) images (no further updates). It matches self-hosted Pro (`postgres:17-alpine`). For production, use an external or managed PostgreSQL: set `postgresql.enabled: false` and `database.host` (see `examples/enterprise-external-db.yaml`). External PostgreSQL needs four databases: `pwpush-pro`, `pwpush-pro-cache`, `pwpush-pro-cable`, and `pwpush-pro-queue`. On install, set `database.password` or `database.existingSecretName`; a generated password cannot connect to an existing server. Upgrades without those values keep the current Secret (lookup reuses `DB_PASSWORD` when present) and warn in NOTES.

When `database.existingSecretName` is set, the app loads these keys from that Secret (`envFrom`): `DB_PASSWORD`, `DATABASE_URL`, `CACHE_DATABASE_URL`, `CABLE_DATABASE_URL`, `QUEUE_DATABASE_URL`, `BLAZER_DATABASE_URL`. Unset behaviour is unchanged. For bundled Postgres, set `postgresql.auth.existingSecret` to the same Secret name and include `password` and `postgres-password` (Helm cannot copy `database.existingSecretName` into the Bitnami subchart).

**Bundled PostgreSQL requires `postgresql.auth.existingSecret`.** Without it, Bitnami generates a different password than the app uses, so the app cannot connect.

- **Install:** the chart fails to render if Enterprise uses the bundled subchart (`postgresql.enabled: true`) and `postgresql.auth.existingSecret` is empty. Set it to a Secret with keys `password` and `postgres-password` (the app Secret created by this chart already includes those keys; `--set postgresql.auth.existingSecret=<release-name>-pwpush-pro`). If you also set `database.existingSecretName`, set `postgresql.auth.existingSecret` to that same name so Bitnami uses it.
- **Upgrade:** the chart does not fail. Postgres keeps the original password in its data volume, so a newly generated password would not work. NOTES prints a warning telling you to point `postgresql.auth.existingSecret` at a Secret that contains the **current** database password (same keys).
- Starter, Advanced, and Enterprise with an external database (`postgresql.enabled: false`) are unaffected.

### Secrets

| Parameter | Description | Default |
|-----------|-------------|---------|
| `secrets.existingSecretName` | Use an existing Kubernetes Secret for encryption keys, license, and (unless `database.existingSecretName` is set) DB credentials | `""` |

On first install the chart generates encryption keys (`SECRET_KEY_BASE`, `PWPUSH_*`) and stores `LICENSE_KEY` / `LICENSE_REGION` in the same Secret. Use placeholders only in values files; do not commit real keys. For GitOps, pre-create the Secret and set `secrets.existingSecretName`. `license.region` is required on install unless `secrets.existingSecretName` is set (`LICENSE_REGION` then comes from that Secret). Upgrades without `license.region` keep working and warn in NOTES.

### Large file uploads (Thruster)

| Parameter | Description | Default |
|-----------|-------------|---------|
| `uploads.httpReadTimeout` | Thruster `HTTP_READ_TIMEOUT` (seconds). Injected only when set. | `900` |
| `uploads.httpWriteTimeout` | Thruster `HTTP_WRITE_TIMEOUT` (seconds). Injected only when set. | `900` |
| `uploads.maxRequestBody` | Thruster `MAX_REQUEST_BODY` (bytes). Injected only when set. `0` is unlimited. | `4294967296` (4 GiB) |
| `uploads.httpIdleTimeout` | Thruster `HTTP_IDLE_TIMEOUT` (seconds). Leave unset; idle keep-alive only. | unset (`60` in the image) |

### Environment Variables

| Parameter | Description | Default |
|-----------|-------------|---------|
| `extraEnv` | Additional env vars in ConfigMap (non-sensitive only) | `{}` |
| `extraSecretEnv` | Additional env vars in Secret (for sensitive values) | `{}` |

### Autoscaling

| Parameter | Description | Default |
|-----------|-------------|---------|
| `autoscaling.enabled` | Enable Horizontal Pod Autoscaler | `false` |
| `autoscaling.minReplicas` | Minimum replicas | `1` |
| `autoscaling.maxReplicas` | Maximum replicas | `5` |
| `autoscaling.targetCPUUtilizationPercentage` | Target CPU utilization | `70` |

## TLS / HTTPS

TLS is handled by the Kubernetes Ingress controller, not the application container. When Ingress TLS is configured, the Ingress terminates HTTPS and forwards requests to the app over HTTP on port 80. Password Pusher Pro detects the original protocol via `X-Forwarded-Proto` headers from the Ingress.

For most deployments, configure TLS via Ingress with cert-manager:

```yaml
ingress:
  enabled: true
  className: nginx
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
    nginx.ingress.kubernetes.io/proxy-body-size: "0"
    nginx.ingress.kubernetes.io/proxy-request-buffering: "off"
    nginx.ingress.kubernetes.io/proxy-read-timeout: "900"
    nginx.ingress.kubernetes.io/proxy-send-timeout: "900"
  hosts:
    - host: push.example.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: push-tls
      hosts:
        - push.example.com
```

## Large file uploads

File pushes are uploaded through the application as one multipart POST, so every hop in front of the pod — Ingress, load balancer, CDN, and the in-container Thruster proxy — must allow the request body and wait long enough for the transfer. The container image and this chart default Thruster **read** and **write** timeouts to **900 seconds** (15 minutes; about 1GB at ~10 Mbps) and cap `MAX_REQUEST_BODY` at **4 GiB** (`4294967296` bytes). Operators with very large files or slow links can raise the timeouts (for example **3600**) and `MAX_REQUEST_BODY`. Set `maxRequestBody` to **0** to restore an unlimited body.

### Thruster timeouts and body cap

The chart injects these into the pod ConfigMap **only when set**, so an empty value leaves the image default in place. `extraEnv` can still override them.

```yaml
uploads:
  httpReadTimeout: 900           # HTTP_READ_TIMEOUT (seconds)
  httpWriteTimeout: 900          # HTTP_WRITE_TIMEOUT (seconds)
  maxRequestBody: "4294967296"   # MAX_REQUEST_BODY (4 GiB); 0 = unlimited
  # httpIdleTimeout: 60          # leave unset; idle keep-alive only, not upload duration
```

Or via `extraEnv`:

```yaml
extraEnv:
  HTTP_READ_TIMEOUT: "3600"
  HTTP_WRITE_TIMEOUT: "3600"
  MAX_REQUEST_BODY: "0"          # unlimited
```

Do **not** raise `HTTP_IDLE_TIMEOUT` for large uploads. It only governs idle keep-alive connections (image default **60** seconds).

### ingress-nginx

ingress-nginx defaults `proxy-body-size` to **1m**, which returns **413** for larger bodies. Recommended annotations (also commented in `values.yaml` and set in `examples/kustomize/patches/add-annotations.yaml`). `proxy-body-size: "0"` leaves the Ingress unlimited; Thruster then applies the 4 GiB `MAX_REQUEST_BODY` cap:

```yaml
ingress:
  annotations:
    nginx.ingress.kubernetes.io/proxy-body-size: "0"            # unlimited (or a documented cap, e.g. "1024m")
    nginx.ingress.kubernetes.io/proxy-request-buffering: "off"  # stream to the app; do not buffer the whole file
    nginx.ingress.kubernetes.io/proxy-read-timeout: "900"       # match Thruster HTTP_READ_TIMEOUT
    nginx.ingress.kubernetes.io/proxy-send-timeout: "900"       # match Thruster HTTP_WRITE_TIMEOUT
```

### Other Ingress controllers

| Controller | Body size | Timeouts (match 900s, or 3600 if you raised Thruster) |
|------------|-----------|--------------------------------------------------------|
| **Traefik** | Middleware `buffering.maxRequestBodyBytes: 0` (0 = unlimited) | `ServersTransport` `forwardingTimeouts.responseHeaderTimeout: 900s` (and/or entrypoint `respondingTimeouts.readTimeout` / `writeTimeout`) |
| **AWS ALB** (AWS Load Balancer Controller) | ALB streams the body (no nginx-style 1m cap) | `alb.ingress.kubernetes.io/load-balancer-attributes: idle_timeout.timeout_seconds=900` (ALB default idle timeout is 60s) |
| **GKE** (GCE Ingress) | No nginx-style 1m cap; size via BackendConfig if you use Cloud Armor / WAF limits | `BackendConfig` `timeoutSec: 900` (GCE default is 30s). Annotate the Service: `cloud.google.com/backend-config: '{"default": "pwpush-pro"}'` |
| **Azure Application Gateway** | If WAF is on, raise max request body size (WAF default is 128 KB) | `appgw.ingress.kubernetes.io/request-timeout: "900"` (default 30s) |

### Cloudflare

Typical Cloudflare plans cap HTTP request bodies at **100MB**. Uploads that pass through Cloudflare cannot exceed that unless your plan raises the cap or those routes skip Cloudflare.

### Ephemeral storage (`/tmp`)

The application may spool an in-flight multipart body under `/tmp`. Size node **ephemeral-storage** (or an `emptyDir` mounted at `/tmp`) to about **2× the largest file**. The security-hardening Kustomize example uses a **100Mi** `/tmp` emptyDir, which is too small for large pushes — raise `sizeLimit` (or omit it) if you accept big files.

```yaml
resources:
  requests:
    ephemeral-storage: 2Gi
  limits:
    ephemeral-storage: 4Gi
```

### PVC sizing (local disk)

For local disk storage, `storage.size` must hold the **retained** volume of file pushes, not just the upload in flight. The Starter default is **5Gi**; raise it (and the storage class) to match how much you keep on disk. Object-storage backends (S3, GCS, Azure, and similar) still need the Thruster and Ingress timeouts above because the web form upload goes through the application.

## Backup & Recovery

### Encryption Secrets

After installation, immediately back up your encryption secrets:

```bash
kubectl get secret <release-name>-pwpush-pro -n <namespace> -o yaml > pwpush-pro-secrets-backup.yaml
```

**Store this file securely.** If you lose these keys, all encrypted data becomes permanently inaccessible.

Secrets are annotated with `helm.sh/resource-policy: keep` -- they are preserved across `helm upgrade` and are not deleted by `helm uninstall`.

### Database

- **Starter/Advanced (SQLite):** The SQLite database files are stored on the PVC mounted at `/opt/PasswordPusher/storage`. Back up the PVC contents regularly.
- **Enterprise (PostgreSQL):** Use standard PostgreSQL backup tools (`pg_dump`) or your cloud provider's managed backup features.

## Upgrading

```bash
helm repo update
helm upgrade my-push pwpush-pro/pwpush-pro
```

Encryption keys and database data are preserved automatically across upgrades.

**SQLite (Starter/Advanced):** upgrades use Recreate, so there is a brief downtime while the old pod is replaced. Data stays on the existing PVC. Override with `strategy.type` if needed.

The chart ships `image.tag` empty so the Deployment uses Chart.yaml `appVersion` (`1.11.0` in 0.2.4). Bumping `appVersion` on a chart release is what changes the pod spec and pulls the new image (`pullPolicy: IfNotPresent`). If you previously set `image.tag: latest` (or `--set image.tag=latest`), remove it or pin a version; `latest` with `IfNotPresent` will not roll out new images.

## Uninstalling

```bash
helm uninstall my-push
```

The Secret and PVC are retained (via `helm.sh/resource-policy: keep`). To fully remove:

```bash
kubectl delete secret <release-name>-pwpush-pro
kubectl delete pvc <release-name>-pwpush-pro-storage
```

## Examples

See the [examples/](examples/) directory for ready-to-use values files:

- `starter-minimal.yaml` -- Starter with Ingress
- `advanced-external-storage.yaml` -- Advanced with S3 storage
- `enterprise-ha.yaml` -- Enterprise HA with bundled PostgreSQL
- `enterprise-external-db.yaml` -- Enterprise with external PostgreSQL (RDS, Cloud SQL, etc.)
- `argocd-application.yaml` -- Argo CD Application manifest
- `kustomize/` -- Kustomize patches and configurations for advanced customizations

For detailed guides, see:
- [Argo CD Guide](ARGOCD.md) -- Argo CD specific documentation
- [Kustomize Guide](KUSTOMIZE.md) -- Kustomize integration documentation

## Support

- Documentation: https://docs.pwpush.com
- Kubernetes (self-hosted Pro): https://docs.pwpush.com/docs/pro-self-hosted-kubernetes/
- Support: https://docs.pwpush.com/docs/support/
- FAQ: https://docs.pwpush.com/docs/faq/
