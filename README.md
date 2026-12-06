# Terraform & Docker: Secure Web Application (Option 1)

**Author:** Krishna Karthik Nanduri — USF, B.S. Computer Science, May 2027

## What this is

A small, practical Infrastructure as Code demo: Terraform provisions exactly
two Docker containers on one user-defined network.

- **Nginx (`nginx-proxy`)** — reverse proxy, the only container exposed to the
  host, on `127.0.0.1:8080`.
- **Flask (`flask-app`)** — application with `/` and `/health` endpoints.
  Its port is **private**: no host port is published, so it is reachable
  only from inside the network, by container name (`flask-app:5000`).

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

## Prerequisites

Terraform and Docker, verified with:

```sh
terraform version
docker version
docker ps
```

## Deploy

```sh
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

## Test

```sh
docker ps
docker network inspect secure-web-net

curl http://127.0.0.1:8080/health   # reaches Flask through Nginx
curl http://127.0.0.1:8080/         # Flask JSON, via Nginx
./test.sh                           # full check, including security headers
                                    # and that Flask :5000 is NOT host-exposed

# Container-to-container check (by name, not IP):
docker exec nginx-proxy wget -qO- http://flask-app:5000/health
docker exec nginx-proxy cat /var/log/nginx/access.log | tail -5
```

## Lifecycle check

```sh
terraform plan
# Expected: No changes.

terraform destroy
```

Evidence from a verified run is in `evidence/`.

## Files

| File | Purpose |
| --- | --- |
| `main.tf` | Provider, network, volume, images, both containers |
| `variables.tf` | Port, image, and network names |
| `outputs.tf` | Nginx URL, container/network/volume names |
| `app/app.py` | Flask app (`/`, `/health`, `/api/info`) |
| `app/Dockerfile` | Flask image, non-root user |
| `app/requirements.txt` | Flask dependency |
| `nginx/nginx.conf` | Reverse proxy, headers, rate limiting (bind-mounted) |
| `test.sh` | Automated end-to-end verification script |
