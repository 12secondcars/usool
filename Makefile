# Usool · every command in CLAUDE.md "Commands". `make help` lists them.
SHELL := /bin/bash
.SHELLFLAGS := -eo pipefail -c
.DEFAULT_GOAL := help
export PATH := /opt/homebrew/bin:$(HOME)/.local/bin:$(PATH)

SIM ?= iPhone 17
SUITES ?= ios ui a11y
ONLY ?=
# The exact runtime the snapshot baselines are recorded on (iOS 26.5, build 23F77; H-34). This Mac has Xcode 27.3
# (27C47) and CI has Xcode 26.6, both with this runtime; only CI proves Xcode 26.6. The simulator scripts fail with a
# clear message if it is not installed. Change it only together with re-recorded baselines.
SIM_RUNTIME ?= com.apple.CoreSimulator.SimRuntime.iOS-26-5
PROJECT := ios/Usool.xcodeproj
BUILD := build
# Parallel testing runs the test classes on simulator clones of the same device (so snapshots stay the same).
# A worker is a simulator, about 1 GB or more. Measured on the 16 GB Mac (see the G2 report): 2 workers already push swap up by 2.5 GB, so the default is 1.
UI_WORKERS ?= 1
IOS_WORKERS ?= 1
PARALLEL_UI = -parallel-testing-enabled YES -parallel-testing-worker-count $(UI_WORKERS) -maximum-parallel-testing-workers $(UI_WORKERS)
# Every run that boots a simulator makes its own for the run and deletes it afterwards (pass or fail), by UDID, with
# any clone xcodebuild left. Inside the quoted command, $$USOOL_SIM_UDID is that device.
WITH_SIM := env SIM='$(SIM)' SIM_RUNTIME='$(SIM_RUNTIME)' ios/Scripts/with-temp-simulator.sh
# One simulator run at a time per checkout (they share build/DerivedData and build/test-ios): a second fails fast, exit 73.
LOCK := BUILD='$(BUILD)' ios/Scripts/sim-lock.sh
TEMP_DEST := platform=iOS Simulator,id=$$USOOL_SIM_UDID
XCPRETTY := $(shell command -v xcbeautify >/dev/null 2>&1 && echo "xcbeautify --quieter" || echo cat)
TOOLS := cd tools && uv run --quiet

.PHONY: help setup ios test-ios test-all test-domain test-ui test-a11y check-ui-split test-scripts snapshots api test-api lint lint-swift lint-python \
        content-extract content content-check content-schema openapi secrets-scan \
        ci ci-guardrails ci-gitleaks ci-content ci-api ci-ios \
        verify-g0 verify-g1 verify-g2 verify-g3 verify-g4

help: ## List every target
	@grep -E '^[a-z0-9-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-16s %s\n", $$1, $$2}'

setup: ## brew bundle, uv sync (api/ and tools/), supabase start
	brew bundle --file=Brewfile
	cd api && uv sync
	cd tools && uv sync
	supabase start

ios: ## Build the app for the iPhone 17 simulator
	mkdir -p $(BUILD)
	$(LOCK) ios bash -c "xcodebuild build -project $(PROJECT) -scheme Usool -destination 'generic/platform=iOS Simulator' \
	  -derivedDataPath $(BUILD)/DerivedData > $(BUILD)/ios-build.log 2>&1 || { tail -50 $(BUILD)/ios-build.log; exit 1; }"
	grep -E '^\*\* BUILD SUCCEEDED \*\*' $(BUILD)/ios-build.log

test-ios: ## Unit + snapshot tests for the app and every package (coverage in build/coverage)
	$(LOCK) test-ios bash -c "WORKERS=$(IOS_WORKERS) BUILD=$(BUILD) PROJECT=$(PROJECT) SIM='$(SIM)' SIM_RUNTIME='$(SIM_RUNTIME)' \
	  XCPRETTY='$(XCPRETTY)' ios/Scripts/test-ios.sh && mkdir -p $(BUILD)/coverage \
	  && xcrun xccov view --report --json $(BUILD)/TestResults.xcresult > $(BUILD)/coverage/coverage.json"

test-all: check-ui-split ## Build once, run SUITES (default "ios ui a11y") on one temporary simulator, one summary; ONLY="<classes>" reruns just those
	$(LOCK) test-all $(WITH_SIM) test-all env BUILD='$(BUILD)' PROJECT='$(PROJECT)' SUITES='$(SUITES)' ONLY='$(ONLY)' \
	  IOS_WORKERS=$(IOS_WORKERS) UI_WORKERS=$(UI_WORKERS) XCPRETTY='$(XCPRETTY)' ios/Scripts/test-all.sh

test-domain: ## swift test in UsoolDomain (no simulator)
	cd ios/Packages/UsoolDomain && swift test

check-ui-split: # every UsoolUITests class runs in test-ui or test-a11y, never both and never neither
	python3 ios/Scripts/check-ui-test-split.py

test-scripts: # shell tests of ios/Scripts (sim-lock.sh, test-all.sh), with fakes, no simulator
	ios/Scripts/tests/test-sim-lock.sh
	ios/Scripts/tests/test-test-all.sh

test-ui: check-ui-split ## XCUITest journeys and the other UI tests (everything except the catalog audit)
	$(LOCK) test-ui $(WITH_SIM) test-ui bash -c 'set -o pipefail; rm -rf $(BUILD)/UITestResults.xcresult; xcodebuild test -project $(PROJECT) -scheme UsoolUITests \
	  -testPlan UsoolUITests -destination "$(TEMP_DEST)" -derivedDataPath $(BUILD)/DerivedData \
	  -resultBundlePath $(BUILD)/UITestResults.xcresult $(PARALLEL_UI) | $(XCPRETTY)'

test-a11y: check-ui-split ## Full catalog accessibility audit (36 shard classes, about 2 hours); result in build/A11yResults.xcresult
	$(LOCK) test-a11y $(WITH_SIM) test-a11y bash -c 'set -o pipefail; rm -rf $(BUILD)/A11yResults.xcresult; xcodebuild test -project $(PROJECT) -scheme UsoolUITests \
	  -testPlan UsoolA11y -destination "$(TEMP_DEST)" -derivedDataPath $(BUILD)/DerivedData \
	  -resultBundlePath $(BUILD)/A11yResults.xcresult $(PARALLEL_UI) | $(XCPRETTY)'

snapshots: ## Snapshot tests; RECORD=1 records new baselines (design-approved only)
	$(LOCK) snapshots $(WITH_SIM) snapshots bash -c 'set -o pipefail; TEST_RUNNER_SNAPSHOT_RECORD=$(RECORD) xcodebuild test \
	  -project $(PROJECT) -scheme Usool -testPlan Usool -destination "$(TEMP_DEST)" -derivedDataPath $(BUILD)/DerivedData \
	  -only-testing:UsoolUIComponentTests | $(XCPRETTY)'

api: ## Run the API locally with reload (mock upstream)
	cd api && USOOL_UPSTREAM=mock uv run uvicorn app.main:app --reload

test-api: ## pytest for api/ with coverage (needs `supabase start` for the RLS tests)
	cd api && uv run pytest

lint: lint-swift lint-python ## swiftlint --strict, ruff, mypy --strict

lint-swift: check-ui-split test-scripts
	swiftlint lint --strict --quiet

lint-python:
	cd api && uv run ruff check . && uv run mypy --strict app tests mock_upstream
	cd tools && uv run --quiet ruff check . && uv run --quiet mypy --strict .

content-extract: ## One-off: prototype dc.html → content/ (don't rerun without asking)
	$(TOOLS) python -m extract_prototype

content: ## Validate content/, build the hashed pack + JSON Schema, copy into the app
	$(TOOLS) python -m build_content build

content-check: ## Content validation only (counts, links, parity, style, reviews)
	$(TOOLS) python -m build_content check

content-schema: ## Export content/content-schema.json from the Pydantic models
	$(TOOLS) python -m build_content schema

OPENAPI_GEN = swift run --quiet --package-path tools/openapi-swift swift-openapi-generator generate
OPENAPI_OUT = ios/Packages/UsoolAPI/Sources/UsoolAPI/Generated

openapi: ## Export api/openapi.json, then regenerate the UsoolAPI client (ADR 020)
	cd api && uv run python -m app.export_openapi
	mkdir -p $(OPENAPI_OUT)
	python3 -I tools/openapi-swift/normalize_contract.py api/openapi.json tools/openapi-swift/.build/contract.json
	$(OPENAPI_GEN) tools/openapi-swift/.build/contract.json --config tools/openapi-swift/types-config.yaml --output-directory $(OPENAPI_OUT)
	$(OPENAPI_GEN) tools/openapi-swift/.build/contract.json --config tools/openapi-swift/client-config.yaml --output-directory $(OPENAPI_OUT)

secrets-scan: ## gitleaks on the working tree and history
	gitleaks git --redact --verbose --exit-code 1 .

# Local CI. `make ci` runs what the five workflows in .github/workflows run, on this machine. Each ci-* group is
# one workflow: the same commands in the same order, so keep a group in step with its workflow file. Machine
# setup steps (checkout, xcode-select, brew install) are left out: `make setup` covers them.
# A group stops at its first failing step, as a CI job does. The other groups still run.
# Each run writes a folder in build/ci/ with summary.log and one log per group. Nothing is deleted.
# Groups run under caffeinate because the UI tests time out if the Mac goes to sleep part way through.
CI_GROUPS ?= ci-guardrails ci-gitleaks ci-content ci-api ci-ios
CI_DIR := $(BUILD)/ci

ci: ## Every CI check on this machine; logs in build/ci/<time>-<commit>/ (CI_GROUPS="ci-ios" runs a subset)
	@sha=$$(git rev-parse --short HEAD); run=$(CI_DIR)/$$(date +%Y%m%d-%H%M%S)-$$sha; mkdir -p $$run; failed=; \
	{ echo "make ci · $$(date) · commit $$sha · $$(git status --porcelain | wc -l | tr -d ' ') uncommitted files"; \
	  xcodebuild -version | tr '\n' ' '; echo; } | tee $$run/summary.log; \
	for group in $(CI_GROUPS); do \
	  start=$$(date +%s); \
	  if caffeinate -i $(MAKE) --no-print-directory $$group > $$run/$$group.log 2>&1; then result=pass; \
	  else result=FAIL; failed="$$failed $$group"; fi; \
	  printf '%-14s %s (%s s)\n' $$group $$result $$(( $$(date +%s) - start )) | tee -a $$run/summary.log; \
	  [ $$result = pass ] || tail -n 30 $$run/$$group.log; \
	done; \
	if [ -z "$$failed" ]; then echo "ci: every group passed"; else echo "ci: failed:$$failed"; fi | tee -a $$run/summary.log; \
	echo "logs: $$run"; [ -z "$$failed" ]

ci-guardrails: # guardrails.yml
	cd tools && uv sync --locked
	cd tools && uv run python -m verify.guardrails
	cd tools && uv run pytest verify/tests/test_constraints.py verify/tests/test_guardrails.py --no-cov

ci-gitleaks: # gitleaks.yml, with the local gitleaks in place of the pinned container
	$(MAKE) secrets-scan

ci-content: # content.yml
	cd tools && uv sync --locked
	cd tools && uv run ruff check . && uv run mypy --strict .
	cd tools && uv run pytest --ignore=verify/tests/test_swiftlint_rules.py
	$(MAKE) content-check

ci-api: # api.yml
	supabase start
	cd api && uv sync --locked
	cd api && uv run ruff check .
	cd api && uv run mypy --strict .
	cd api && uv run pytest --cov
	cd api && uv run --with pip-audit pip-audit

ci-ios: # ios.yml
	$(MAKE) lint-swift
	cd tools && uv sync --locked && uv run pytest verify/tests/test_swiftlint_rules.py --no-cov
	$(MAKE) ios
	$(MAKE) test-ios
	$(MAKE) test-ui
	$(MAKE) test-a11y

verify-g0: ## Phase gate G0 (frozen after g0-complete)
	$(TOOLS) python -m verify.verify_g0
verify-g1: ## Phase gate G1
	$(TOOLS) python -m verify.verify_g1
verify-g2: ## Phase gate G2
	$(TOOLS) python -m verify.verify_g2
verify-g3: ## Phase gate G3
	$(TOOLS) python -m verify.verify_g3
verify-g4: ## Phase gate G4
	$(TOOLS) python -m verify.verify_g4
