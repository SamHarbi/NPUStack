PYTHON ?= python3

.PHONY: help up down logs allowlist allowlist-watch

help:
	@echo "NPUStack (npu-llm) - local helpers"
	@echo "  make up               - start the stack with podman compose"
	@echo "  make down             - stop the stack"
	@echo "  make logs             - follow stack logs"
	@echo "  make allowlist        - render the Squid allowlist from JSON"
	@echo "  make allowlist-watch  - approve blocked domains with notifications"

up: allowlist
	podman compose -f compose.yaml up -d

down:
	podman compose -f compose.yaml down

logs:
	podman compose -f compose.yaml logs -f

allowlist:
	$(PYTHON) scripts/squid-allowlist.py render

allowlist-watch:
	$(PYTHON) scripts/squid-allowlist.py watch
