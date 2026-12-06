.PHONY: init fmt validate plan apply test no-changes destroy clean

init:
	terraform init

fmt:
	terraform fmt -recursive

validate:
	terraform validate

plan:
	terraform plan

apply:
	terraform apply -auto-approve

test:
	./test.sh
	docker exec nginx-proxy wget -qO- http://flask-app:5000/health

no-changes:
	terraform plan -detailed-exitcode

destroy:
	terraform destroy -auto-approve

clean:
	rm -rf .terraform tfplan terraform.tfstate terraform.tfstate.backup
