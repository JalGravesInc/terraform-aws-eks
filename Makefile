.PHONY: test
SHELL := /bin/bash
export SELF ?= $(MAKE)
.SHELLFLAGS += -e
.ONESHELL: test/apply

profile ?= development

## Install pre-commit hooks
pre-commit/install:
	pre-commit install --install-hooks --allow-missing-config -t pre-commit -t prepare-commit-msg

## Format Terraform code
fmt:
	terraform fmt --recursive

## Run a test plan in examples/conmplete
plan:
	cd examples/complete && \
		terraform init && \
		aws-vault exec $(profile):dev -- terraform plan

## This will create resources in jalgravesinc AWS dev account, test the output values and destroy them
test:
	cd test/src && \
		go mod download && \
		aws-vault exec $(profile):dev -- go test -v -timeout 10m -run TestExamplesComplete

## Destroy resources created via testing
destroy:
	cd examples/complete && \
		aws-vault exec $(profile) -- terraform destroy

## Clean up tfstate files in examples/complete
test/clean:
	rm -rf examples/complete/*.tfstate* || true
	rm -rf examples/complete/.terraform || true

## Show available commands
help:
	@printf "Available targets:\n\n"
	@$(SELF) -s help/generate | grep -E "\w($(HELP_FILTER))"

help/generate:
	@awk '/^[a-zA-Z\_0-9%:\\\/-]+:/ { \
		helpMessage = match(lastLine, /^## (.*)/); \
		if (helpMessage) { \
			helpCommand = $$1; \
			helpMessage = substr(lastLine, RSTART + 3, RLENGTH); \
			gsub("\\\\", "", helpCommand); \
			gsub(":+$$", "", helpCommand); \
			printf "  \x1b[32;01m%-35s\x1b[0m %s\n", helpCommand, helpMessage; \
		} \
	} \
	{ lastLine = $$0 }' Makefile | sort -u
	@printf "\n\n"
