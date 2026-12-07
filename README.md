# CI/CD Pipeline Integration — Secure Web Application

**Author:** Krishna Karthik Nanduri — USF, B.S. Computer Science, May 2027
**Repository:** https://github.com/lordK2/terraform-docker-secure-web-app
**Deployment environment:** Local Docker, deployed by Terraform on a GitHub-hosted runner (Option A)

## What this is

A complete CI/CD pipeline for a small, practical secure web application,
built directly on the earlier Terraform assignment (Option 1: Nginx + Flask).
Terraform provisions exactly two Docker containers on one user-defined network.

- **Nginx (`nginx-proxy`)** — reverse proxy, the only container exposed to the
  host, on `127.0.0.1:8080`.
- **Flask (`flask-app`)** — application with `/`, `/health`, and `/api/info`
  endpoints. Its port is **private**: no host port is published, so it is
  reachable only from inside the network, by container name (`flask-app:5000`).

Industry focus: application security and reverse proxies.

### Beyond the lecture examples

- Security headers set by Nginx (`X-Content-Type-Options`,
  `X-Frame-Options`, `Content-Security-Policy`, `Referrer-Policy`),
  `server_tokens off`, and a JSON 404 response.
- Rate limiting in Nginx (10 req/s per client IP, burst 20).
- Flask runs as a non-root user in its image.
- Healthchecks for both containers in Terraform.
- A named volume (`nginx-logs`) persists Nginx access/error logs across
  container recreates, and the Nginx config is bind-mounted read-only,
  so it can be changed without rebuilding an image.
- `test.sh` verifies the whole path and fails (non-zero exit) if Flask
  is reachable directly from the host.
- `network_mode = "bridge"` is pinned on both containers: without it, the
  Docker provider records `bridge` in state while the config leaves it
  null, so a second `terraform plan` wrongly wants to replace both
  containers. Pinning it makes the second plan report “No changes”.

## How the pipeline works

```
push / pull request to main ──► CI job ──► CD job ──► destroy (cleanup)
                                  │            │
                                  │            ├─ terraform apply (2 containers)
                                  │            ├─ curl + test.sh smoke tests
                                  │            ├─ second plan: “No changes”
                                  │            └─ terraform destroy + confirm
                                  ├─ pytest unit tests (tests/test_app.py)
                                  ├─ docker build flask-app:ci + smoke test
                                  └─ terraform fmt + validate
```

The workflow is `.github/workflows/verify.yml` (“CI/CD Pipeline”).
It has two jobs: **CI — test and build** and **CD — deploy and verify**
(which `needs: ci`, so nothing deploys unless the tests pass).

### How GitHub Actions connects to the deployment environment

There is no separate server and no cloud credentials. The pipeline runs on
a GitHub-hosted `ubuntu-latest` runner, which ships with Docker, and the
runner **is** the deployment environment: the Terraform Docker provider
(`kreuzwerker/docker`) talks to the runner’s local Docker daemon and
provisions the containers there. Each run is ephemeral — the runner is
discarded afterwards — so the workflow destroys the infrastructure at the
end of every run (after collecting the verification evidence) to leave
nothing behind. The application is proven running *during* the run, by
the curl checks and `test.sh` in the “Verify through Nginx” step.

## Requirements map

| # | Requirement | Where it is demonstrated |
| --- | --- | --- |
| 1 | Git/GitHub | This repository: app code, `.tf` files, `.github/workflows/verify.yml`, `app/Dockerfile` |
| 2 | Automated CI trigger | Workflow triggers on `push` and `pull_request` to `main` (plus manual `workflow_dispatch`); every push starts a run automatically |
| 3 | GitHub Actions (builder) | Workflow checks out the repo, builds the `flask-app:ci` Docker image, runs it standalone, and executes `terraform apply` |
| 4 | Terraform (deployer) | `kreuzwerker/docker` provider provisions 2 containers, 1 custom network, 1 named volume; `terraform plan` shows 6 to add |
| 5 | Docker (runtime) | Containers run on the runner; `curl http://127.0.0.1:8080/health` returns `{"status":"ok"}`, `test.sh` prints “ALL CHECKS PASSED” |

## Prerequisites

Terraform and Docker, verified with:

```sh
terraform version
docker version
docker ps
```

## Deploy (locally)

```sh
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

## Test

```sh
# Unit tests (also run in the CI job):
python3 -m pytest tests/ -v

docker ps
docker network inspect secure-web-net

curl http://127.0.0.1:8080/health   # reaches Flask through Nginx
curl http://127.0.0.1:8080/         # Flask JSON, via Nginx
chmod +x test.sh && ./test.sh      # full check, including security headers
                                    # and that Flask :5000 is NOT host-exposed

# Container-to-container check (by name, not IP):
docker exec nginx-proxy wget -qO- http://flask-app:5000/health
docker logs nginx-proxy | head
```

## Lifecycle check

```sh
terraform plan
# Expected: No changes.

terraform destroy
```

Evidence from verified runs is in `evidence/`, and the passing
GitHub Actions run is linked from the Canvas report.

## Files

| File | Purpose |
| --- | --- |
| `main.tf` | Provider, network, volume, images, both containers |
| `variables.tf` | Port, image, and network names |
| `outputs.tf` | Nginx URL, container/network/volume names |
| `app/app.py` | Flask app (`/`, `/health`, `/api/info`) |
| `app/Dockerfile` | Flask image, non-root user |
| `app/requirements.txt` | Flask dependency |
| `tests/test_app.py` | Flask unit tests (CI job) |
| `nginx/nginx.conf` | Reverse proxy, headers, rate limiting (bind-mounted) |
| `test.sh` | Automated end-to-end verification script |
| `.github/workflows/verify.yml` | CI/CD pipeline (CI test/build job + CD deploy/verify job) |
