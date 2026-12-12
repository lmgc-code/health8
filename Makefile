# SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
# SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
# SPDX-FileCopyrightText: Copyright Contributors to the Health8
# SPDX-License-Identifier: Apache-2.0

# Makefile - health8/ vertical group
#
# Group build in DAG order: the health8-sdk facade first, then the services.
# NO docker-compose here - the platform group (../sentin8/) owns the dev
# infra (PostgreSQL 18 + Valkey); this vertical's services consume it over
# localhost. Each child repo is independent; its own `cargo build` is
# self-sufficient - this file is convenience.

SHELL := /bin/bash
CARGO ?= cargo

# Build identity stamps: the stamps ride the SAME shell line as the cargo
# command - make runs each recipe line in its own shell, so a standalone
# `export` line would evaporate before cargo starts. The hash resolves via
# plain `git` - never a hardcoded value.
RELEASE ?=
stamp_env = SENTIN8_BUILD_PROFILE=$(if $(RELEASE),release,debug) SENTIN8_GIT_SHA=$$(git rev-parse --short HEAD 2>/dev/null)

# One shared build folder for the whole group. A service build is about
# 4 GB, almost all of it shared dependency code; building each service
# into its own folder multiplies that by the number of services. The
# folder sits under the tree's scratch area and never gets committed.
SHARED_TARGET := $(abspath ../.tmp)/h8-target

SERVICES := cdr terminology consent workflow fhir openehr interop
APPS := ehealth eclinician eadmin

.PHONY: help build build-sdk build-services build-cli build-apps \
	test test-sdk test-services test-openapi clean enroll status \
	start stop

help: ## Show this help
	@echo "health8/ vertical group"
	@grep -E '^[a-z-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

build: build-sdk build-services build-cli build-apps ## Build the group in DAG order

build-sdk: ## Build the health8 facade workspace (services depend on this)
	@cd health8-sdk && $(call stamp_env,health8-sdk) CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) build $(RELEASE)

build-services: build-sdk ## Build every health8 service repo
	@for s in $(SERVICES); do \
		echo "=== health8-$$s ==="; \
		(cd health8-$$s && $(call stamp_env,health8-$$s) CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) build $(RELEASE)) || exit 1; \
	done

build-cli: build-services ## Build the health8-cli tool
	@cd health8-cli && $(call stamp_env,health8-cli) CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) build $(RELEASE)

build-apps: ## Build every health8 Flutter app
	@for a in $(APPS); do \
		echo "=== health8-$$a ==="; \
		(cd health8-$$a && flutter build web) || exit 1; \
	done

test: test-sdk test-services ## Run the SDK facade tests + per-service suites
	@cd health8-cli && CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) test

test-sdk: ## Run the SDK facade tests
	@cd health8-sdk && CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) test

test-services: ## Run every service suite (a failure fails the build)
	@for s in $(SERVICES); do \
		echo "=== test: health8-$$s ==="; \
		(cd health8-$$s && CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) test) || exit 1; \
	done

test-openapi: ## Run every drift-guard test (router against spec)
	@for s in $(SERVICES); do \
		echo "==> drift-guard: health8-$$s"; \
		(cd health8-$$s && CARGO_TARGET_DIR=$(SHARED_TARGET) $(CARGO) test --test openapi_drift) || exit 1; \
	done

clean: ## Clean every child repo (build output, local .run/.tmp)
	@for d in $$(ls -d health8-*/ 2>/dev/null); do \
		[ -f "$$d/Makefile" ] || continue; \
		echo "==> clean: $$d"; \
		$(MAKE) --no-print-directory -C "$$d" clean || exit 1; \
	done
	@rm -rf $(SHARED_TARGET)

enroll: ## Enroll every health8 repo (composable registration)
	@$(CLI_RUN) vertical init $(patsubst %,$(abspath health8-%),$(SERVICES))
	@$(CLI_RUN) vertical enroll $(patsubst %,$(abspath health8-%),$(SERVICES)) \
		$(patsubst %,$(abspath health8-%),$(APPS))

status: ## Per-repo HEADs
	@for d in */; do \
		[ -d "$$d/.git" ] || continue; \
		printf "%-22s %s\n" "$$d" "$$(git -C $$d log --oneline -1 2>/dev/null | head -c 60)"; \
	done

# Fleet run (the three-level rule): `make start` boots ONLY the platform
# base + THIS vertical - the boot pin when captain is down, the
# idempotent `captain start <types>` API form when it is up.
SERVICE_TYPES := $(patsubst %,health8:%,$(SERVICES))
PLATFORM_BASE := sentin8:acme,sentin8:auth,sentin8:proxy,sentin8:bus,sentin8:sys,sentin8:bff,sentin8:web
GROUP_SCOPE := $(PLATFORM_BASE),$(SERVICE_TYPES)

TREE_ROOT := $(abspath ..)
PLATFORM := $(TREE_ROOT)/sentin8
CLI_DIR := $(PLATFORM)/sentin8-cli
ROOT_ENV := $(TREE_ROOT)/.env
CLI_BIN := $(firstword $(wildcard $(CLI_DIR)/target/debug/sentin8-cli))
CLI_RUN = $(if $(CLI_BIN),$(CLI_BIN),cargo run --quiet --manifest-path $(CLI_DIR)/Cargo.toml --bin sentin8-cli --)

start: ## Start THIS group: platform base + health8
	@test -f $(ROOT_ENV) || { echo "ERROR: no $(ROOT_ENV) - copy .env.example" >&2; exit 1; }
	export SENTIN8_PG_POOL_MAX=$${SENTIN8_PG_POOL_MAX:-8}; \
	set -a; . $(ROOT_ENV); set +a; \
	export SENTIN8_RUN_DIR="$(TREE_ROOT)/.run"; \
	export SENTIN8_LOG_DIR="$(TREE_ROOT)/.run/logs"; \
	export SENTIN8_CAPTAIN_SOCK="$(TREE_ROOT)/.run/captain.sock"; \
	if $(CLI_RUN) captain services --no-infra >/dev/null 2>&1; then \
		echo "captain running - starting health8 via API (idempotent)"; \
		for t in $(SERVICE_TYPES); do $(CLI_RUN) captain start "$$t" || exit 1; done; \
	else \
		echo "captain down - booting: $(GROUP_SCOPE)"; \
		export SENTIN8_SERVICES="$(GROUP_SCOPE)"; \
		$(CLI_RUN) captain start; \
	fi

stop: ## Stop ONLY this group's instances; captain + platform stay up
	@export SENTIN8_RUN_DIR="$(TREE_ROOT)/.run"; \
	export SENTIN8_CAPTAIN_SOCK="$(TREE_ROOT)/.run/captain.sock"; \
	keys=""; \
	for t in $(SERVICE_TYPES); do \
		rows=$$($(CLI_RUN) captain services --no-infra 2>/dev/null | awk -v t="$$t" '$$1==t {print $$(NF-1)}'); \
		keys="$$keys $$rows"; \
	done; \
	keys=$${keys# }; \
	if [ -z "$$keys" ]; then echo "health8: not running"; exit 0; fi; \
	for k in $$keys; do echo "stopping $$k"; $(CLI_RUN) captain stop-instance "$$k" || exit 1; done

