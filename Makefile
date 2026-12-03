MAKEFLAGS += --warn-undefined-variables --no-builtin-rules
SHELL := /usr/bin/env bash

# The `--norc` option prevents "PS1: unbound" errors.
# If Bash thinks it is being run with its standard input connected to a network
# connection (such as via SSH or via Docker), it reads and executes commands
# from ~/.bashrc, regardless of whether it thinks it is in interactive mode.
# Bash does not set PS1 in non-interactive environments. But on Ubuntu 24.04 the
# default /etc/bash.bashrc file assumes that PS1 is set.
#
# See https://www.gnu.org/software/bash/manual/bash.html#Invoked-by-remote-shell-daemon
.SHELLFLAGS := --norc -euo pipefail -c
.DEFAULT_GOAL := help
.DELETE_ON_ERROR:
.SUFFIXES:

# Set empty value for MAKECMDGOALS to prevent the "warning: undefined variable 'MAKECMDGOALS'"
# warning from happening when running make without arguments
MAKECMDGOALS ?=

##
# Git and versioning information
##

git_version := $(shell git describe --tags --always --match='v*' --abbrev=14 --dirty)
VERSION ?= $(git_version)

##@ Linting and static checks

.PHONY: lint ty ruff

lint: ruff ty  ## Lint files

ty:  ## Run ty
	@uv run ty check

ruff:  ## Run ruff check
	@uv run ruff check .

fmt:  ## Format code with ruff
	@uv run ruff format .

##@ Testing

.PHONY: test test-cov-html

test: lint  ## Run tests
	@uv run pytest

test-cov: lint  ## Run test coverage
	@uv run pytest -q --cov=logdigest --cov-report=term-missing --cov-branch

test-cov-html: lint  ## Run test coverage
	@uv run pytest -q \
		--cov=logdigest \
		--cov-report=term-missing \
		--cov-report=html \
		--cov-branch \
		&& open htmlcov/index.html

##@ Build

.PHONY: bake clean lint-docker

bake: lint-docker  ## Bake Docker image locally
	@VERSION=$(VERSION) docker buildx bake image-local

clean:  ## Clean all temporary files
	@rm -rfv htmlcov

lint-docker:  ## Run hadolint
	@hadolint Dockerfile

##@ Helpers
.PHONY: help

# See: https://www.thapaliya.com/en/writings/well-documented-makefiles/
help:  ## Display this help
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)
