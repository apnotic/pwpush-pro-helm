# Changelog

Release notes for the `pwpush-pro` Helm chart. chart-releaser copies this file into each GitHub Release body (entire file, latest version first).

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
