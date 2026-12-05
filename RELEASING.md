# Releasing New Chart Versions

This document explains how to release new versions of the Password Pusher Pro Helm chart.

## How Releases Work

Two GitHub Actions workflows run independently on push to `main` (release does **not** wait for CI):

1. **[CI workflow](.github/workflows/ci.yml)** runs on every push and PR -- lints and template-renders all three tiers (Starter, Advanced, Enterprise)
2. **[Release workflow](.github/workflows/release.yml)** runs on every push to `main` -- detects version changes in `Chart.yaml`, packages the chart, creates a GitHub Release, and updates `index.yaml` on the `gh-pages` branch

The chart is consumed via:

```bash
helm repo add pwpush-pro https://apnotic.github.io/pwpush-pro-helm
```

## Release Process

### 1. Bump the chart version

Edit `charts/pwpush-pro/Chart.yaml` and bump the `version` field following [Semantic Versioning](https://semver.org/):

| Bump | When | Example |
|------|------|---------|
| **Patch** | Bug fixes, doc updates, dependency bumps | 0.1.0 -> 0.1.1 |
| **Minor** | New features, new values, non-breaking changes | 0.1.0 -> 0.2.0 |
| **Major** | Breaking changes to values schema or behavior | 0.1.0 -> 1.0.0 |

Always set `appVersion` to the container image tag this chart ships (registry tags omit the git `v` prefix, e.g. `1.11.0` not `v1.11.0`). `image.tag` defaults to empty and templates fall back to `appVersion`, so bumping `appVersion` is what makes `helm upgrade` roll out a new image. Users can still pin `image.tag` explicitly.

### 2. Add release notes

Every version bump **must** include both of the following in the same commit:

1. **Changelog** -- add a new version section at the top of [`charts/pwpush-pro/CHANGELOG.md`](charts/pwpush-pro/CHANGELOG.md) (keep older sections). chart-releaser copies this whole file into the GitHub Release body, so put the newest version first.
2. **Artifact Hub changelog** -- replace the `artifacthub.io/changes` annotation in `charts/pwpush-pro/Chart.yaml` with a structured list of this version's changes (`kind` + `description`). Valid kinds: `added`, `changed`, `deprecated`, `removed`, `fixed`, `security`.

Do not bump `version` without these updates. The GitHub Release is created only when `Chart.yaml` `version` changes; notes added without a version bump do not rewrite an existing release.

### 3. Update dependencies (if needed)

Only required when changing the Bitnami PostgreSQL subchart version in `Chart.yaml`:

```bash
helm dependency update charts/pwpush-pro
```

### 4. Commit and push

```bash
git add -A
git commit -m "Release chart version X.Y.Z"
git push
```

CI and the release workflow both start on the push to `main`. They do not depend on each other -- a red CI run does not stop a release. Lint and template-render locally (or wait for the CI workflow on the PR) before merging.

### 5. Verify

- Check [GitHub Actions](https://github.com/apnotic/pwpush-pro-helm/actions) for green CI and Release runs
- Confirm the new [GitHub Release](https://github.com/apnotic/pwpush-pro-helm/releases) was created and its body matches `CHANGELOG.md`
- Optionally verify the published chart:

```bash
helm repo update
helm search repo pwpush-pro
```

## Updating the Container Image Tag

When a new Password Pusher Pro container image is published to `registry.apnotic.com`:

1. Update `appVersion` in `Chart.yaml` to the new image tag (no `v` prefix; see `apnotic/pwpush-pro` `VERSION`, git tags `vX.Y.Z`, and https://docs.pwpush.com/releases/pro.json)
2. Leave `image.tag` empty in `values.yaml` so templates use `{{ .Values.image.tag | default .Chart.AppVersion }}`
3. Bump the chart `version` (at minimum a patch bump)
4. Add a changelog entry and refresh `artifacthub.io/changes`
5. Commit and push

Do not set `image.tag: latest` in the chart defaults. That value never changes, so with `pullPolicy: IfNotPresent` nodes keep the cached image and `helm upgrade` will not roll out the new release. Users who want to pin a version can still set `image.tag` in their values.

## Rollback

- Previous chart versions remain available in the Helm repo
- Pin to a specific version: `helm install ... --version 0.1.0`
- To remove a broken release, delete the GitHub Release and re-run the workflow

## Notes

- chart-releaser updates only `index.yaml` on `gh-pages`. Leave packaged `.tgz` files (GitHub Release assets) and the landing page (`index.html`, `.nojekyll`) in place.
- Chart releases are immutable. To fix a released version, bump the version number and release again.
- The `skip_existing: true` flag in the release workflow prevents failures when re-pushing the same version.
- `CR_RELEASE_NOTES_FILE` is `CHANGELOG.md`, relative to the chart directory. chart-releaser v1.6.1 reads that file from the packaged chart; if it is missing, the GitHub Release body falls back to the chart `description`.
