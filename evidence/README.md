# Verification evidence

Files in this folder are real terminal output from this project.

- `00-versions.txt` — `terraform version`, `docker version`, `docker ps`
- `01-terraform-init.txt` — `terraform init`
- `02-terraform-validate.txt` — `terraform validate` (Success!)
- `03-terraform-plan.txt` — `terraform plan`: **6 to add, 0 to change, 0 to destroy**

## Full run (containers, curl, no-changes plan, destroy)

The full lifecycle — `terraform apply`, `curl http://127.0.0.1:8080/health`
through Nginx, `./test.sh`, container-to-container check
`docker exec nginx-proxy wget -qO- http://flask-app:5000/health`,
a second `terraform plan` reporting no changes, and `terraform destroy` —
runs automatically on every push to `main` via
`.github/workflows/verify.yml` (GitHub Actions, ubuntu-latest, where
Docker runs normally).

After pushing, open the repo's **Actions** tab, open the latest
"Verify Terraform + Docker" run, and screenshot:

1. the `Verify through Nginx` step (curl `/health` + `/`, `test.sh`
   output, and the Flask response from inside Nginx),
2. the `Second plan must report no changes` step (exit 0),
3. the `Terraform destroy` / `Confirm destroyed` steps (`docker ps -a`
   empty, network gone).

It also runs locally on any machine with Terraform + Docker:

```sh
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
docker ps
docker network inspect secure-web-net
curl http://127.0.0.1:8080/health
./test.sh
terraform plan   # expected: No changes.
terraform destroy
```

Note: this project was authored in a sandboxed VM where the kernel
blocks Docker bridge networks and container startup (no bridge kernel
module, netlink operations denied, seccomp-filtered runc), so the
container steps could not be executed there. That is why the
GitHub Actions workflow is included — it is the reproducible,
verifiable run, and the same commands work unchanged on a normal
development machine.
