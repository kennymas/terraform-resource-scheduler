.PHONY: init plan apply destroy fmt validate lint clean docs

# =============================================================================
# AWS Resource Scheduler — Terraform Commands
# =============================================================================

# Default target
help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# --- Core Terraform Workflow ---

init: ## Initialize Terraform (download providers)
	terraform init

plan: ## Preview changes
	terraform plan -out=tfplan

apply: ## Apply changes (with auto-approve)
	terraform apply tfplan

apply-interactive: ## Apply changes (interactive confirmation)
	terraform apply

destroy: ## Destroy all resources (interactive)
	terraform destroy

# --- Code Quality ---

fmt: ## Format all .tf files
	terraform fmt -recursive

validate: ## Validate configuration
	terraform validate

lint: fmt validate ## Format + validate

# --- Utilities ---

output: ## Show all outputs
	terraform output

state: ## List resources in state
	terraform state list

refresh: ## Refresh state from AWS
	terraform refresh

# --- Cleanup ---

clean: ## Remove local Terraform files (keep .tf and .tfvars)
	rm -rf .terraform/
	rm -f .terraform.lock.hcl
	rm -f tfplan
	rm -f terraform.tfstate.backup

# --- Documentation ---

docs: ## Generate terraform-docs (requires terraform-docs installed)
	terraform-docs markdown table . > INPUTS.md

# --- Multi-Environment ---

plan-dev: ## Plan for dev environment
	terraform plan -var-file=envs/dev.tfvars -out=tfplan

plan-staging: ## Plan for staging environment
	terraform plan -var-file=envs/staging.tfvars -out=tfplan

apply-dev: ## Apply for dev environment
	terraform apply -var-file=envs/dev.tfvars

apply-staging: ## Apply for staging environment
	terraform apply -var-file=envs/staging.tfvars
