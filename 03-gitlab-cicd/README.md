# GitLab CI/CD Pipelines

Reusable GitLab CI pipelines for containerized applications and Terraform, covering lint → test → build → security scan → deploy, with environments, manual production gates and automatic rollback.

## Application pipeline flow

```mermaid
flowchart LR
    lint --> test --> build --> scan
    scan --> stg[deploy:staging<br/>auto on main]
    stg --> smoke[smoke-test]
    smoke --> prod[deploy:production<br/>manual, tags only]
    prod -->|failure| rb[helm rollback]
```

## Files

| File | Purpose |
|---|---|
| `.gitlab-ci.yml` | Application pipeline: includes the templates below |
| `templates/docker-build.yml` | Kaniko-free Docker build with BuildKit layer caching, pushes to GitLab registry |
| `templates/security.yml` | Trivy image scan, Gitleaks secret detection, SAST |
| `templates/helm-deploy.yml` | Hidden `.helm_deploy` job reused by every environment |
| `terraform.gitlab-ci.yml` | fmt / validate / tflint / checkov / plan / manual apply |

## Highlights

- **Immutable images** tagged with `$CI_COMMIT_SHORT_SHA`; release tags add semver tags.
- **Registry layer caching** (`--cache-from`) cuts build time on unchanged dependencies.
- **Shift-left security** — pipeline fails on HIGH/CRITICAL CVEs with a fix available, and on any leaked secret.
- **`helm upgrade --atomic`** rolls back automatically if the release fails health checks.
- **Protected environments** — production deploy only from protected tags with manual approval.
- **`rules:` instead of `only/except`**, plus `interruptible: true` to cancel stale pipelines.
- **Merge request pipelines** with Terraform plan output attached as an artifact for review.
