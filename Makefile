.PHONY: slow status agent redis-audit status-loop
# Makefile: API route helpers only (execution + status checking)
# Override with: API=http://localhost:8000 DISH="Ramen" TASK=<uuid>
# Examples:
#   make slow DISH="Beef Stew" && make status-loop TASK=<id>
#   make agent DISH="Ramen"
#   make status TASK=<id>

SHELL := /bin/bash   # ensure bash semantics

# Backend base URL and parameters (no trailing spaces)
API ?= http://localhost:8000
# Task id for status calls
TASK ?=
# Default dish name
DISH ?= Ramen

slow:
 	# Background slow cook; copy X-Task-ID then poll via status/status-loop
	@echo "[api] BASE=$(strip $(API))"
	@echo "[api] POST /slow_cook dish=$(DISH)"
	@echo "[cmd] curl -i $(strip $(API))/slow_cook -H 'Content-Type: application/json' -d '{\"dish\":\"$(DISH)\"}'"
	@curl -fSs -i $(strip $(API))/slow_cook -H 'Content-Type: application/json' -d '{"dish":"$(DISH)"}' | tee /dev/stderr | sed -n 's/^x-task-id: \(.*\)$$/TASK=\1/ip' || true

status:
 	# Fetch a task's status and data
	@test -n "$(TASK)" || (echo 'TASK is required, e.g. make status TASK=<id>'; exit 1)
	@echo "[api] BASE=$(strip $(API))"
	@echo "[api] GET /status/$(TASK)"
	@echo "[cmd] curl $(strip $(API))/status/$(TASK)"
	@curl -fSs $(strip $(API))/status/$(TASK) | cat

agent:
 	# Background agent route (requires OPENAI_API_KEY); prints X-Task-ID
	@echo "[api] BASE=$(strip $(API))"
	@echo "[api] POST /slow_cook_agent dish=$(DISH)"
	@echo "[cmd] curl -i $(strip $(API))/slow_cook_agent -H 'Content-Type: application/json' -d '{\"dish\":\"$(DISH)\"}'"
	@curl -fSs -i $(strip $(API))/slow_cook_agent -H 'Content-Type: application/json' -d '{"dish":"$(DISH)"}' | tee /dev/stderr | sed -n 's/^x-task-id: \(.*\)$$/TASK=\1/ip' || true

redis-audit:
 	# Inspect Redis keys/values using docker-run redis-cli on compose network
	@echo "[redis] auditing keys via scripts/redis_audit.sh"
	@test -x scripts/redis_audit.sh || chmod +x scripts/redis_audit.sh
	@./scripts/redis_audit.sh

status-loop:
 	# Poll a task 10 times at 2s intervals (uses scripts/check_status.sh)
	@test -n "$(TASK)" || (echo 'TASK is required, e.g. make status-loop TASK=<id>'; exit 1)
	@test -x scripts/check_status.sh || chmod +x scripts/check_status.sh
	@printf '[api] BASE=%s\n' "$(strip $(API))"
	@printf '[loop] polling /status/%s 10x @ 2s\n' "$(TASK)"
	@API=$(strip $(API)) scripts/check_status.sh $(TASK) 10
