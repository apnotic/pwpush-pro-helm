# Changelog

Release notes for the `pwpush-pro` Helm chart. chart-releaser copies this file into each GitHub Release body (entire file, latest version first).

## 0.2.0

Large file upload support.

### Added

- `uploads.httpReadTimeout` and `uploads.httpWriteTimeout` values, both defaulting to `900` (15 minutes). They set Thruster's `HTTP_READ_TIMEOUT` and `HTTP_WRITE_TIMEOUT`. Set either to `""` to use the image default. `extraEnv` still takes precedence.
- ingress-nginx large-upload annotations documented in `values.yaml` and used in the examples: `proxy-body-size: "0"`, `proxy-request-buffering: "off"`, `proxy-read-timeout` and `proxy-send-timeout` set to `"900"`.
- README section "Large file uploads".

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
