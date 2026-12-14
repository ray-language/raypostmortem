# raypostmortem — common tasks. `make` (or `make help`) lists them.

.DEFAULT_GOAL := help
.PHONY: help build test test-native fmt clean

help: ## List the targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-12s %s\n", $$1, $$2}'

build: ## The native binary, ./raypostmortem
	rm -f raypostmortem
	ray build --native --release -o raypostmortem src/main.ray

test: ## Tests on the VM (an MCP server over HTTP and the scripted model, in-process)
	ray test

test-native: ## The same tests as native binaries
	ray test --native

fmt: ## Format the sources
	ray fmt -w src tests

clean: ## Remove the binary
	rm -f raypostmortem
