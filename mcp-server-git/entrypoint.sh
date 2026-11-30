#!/usr/bin/env bash
# Supervise the git MCP servers, GitHub's MCP server and Caddy in one
# container. The container stops as a unit as soon as any child exits.
set -Eeuo pipefail

export HOME="${HOME:-/tmp}"

pids=()

shutdown() {
	trap - TERM INT
	if ((${#pids[@]} > 0)); then
		kill -TERM "${pids[@]}" 2>/dev/null || true
		wait "${pids[@]}" 2>/dev/null || true
	fi
}

trap shutdown TERM INT

echo "mcp-git: starting git MCP server on 0.0.0.0:${PORT:-8082}" >&2
mcp-server-git --transport streamable-http &
pids+=("$!")

echo "mcp-git: starting clone MCP server on 0.0.0.0:8085" >&2
PAT="${GITHUB_PERSONAL_ACCESS_TOKEN:-}" \
	HOST=0.0.0.0 \
	PORT=8085 \
	MCP_PATH=/mcp \
	CLONE_ROOT=/workspace \
	/opt/clone-mcp-venv/bin/python /opt/clone-mcp/mcp_git_server.py &
pids+=("$!")

if [[ -n "${GITHUB_PERSONAL_ACCESS_TOKEN:-}" ]]; then
	echo "mcp-git: starting GitHub MCP server on 127.0.0.1:8084" >&2
	github-mcp-server http --port 8084 --listen-host 127.0.0.1 &
	pids+=("$!")

	echo "mcp-git: starting Caddy on 0.0.0.0:8083" >&2
	caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
	pids+=("$!")
else
	echo "mcp-git: GITHUB_PERSONAL_ACCESS_TOKEN is empty; GitHub MCP on :8083 is disabled" >&2
fi

set +e
wait -n
status=$?
set -e

echo "mcp-git: a child exited with status ${status}; shutting down" >&2
shutdown
exit "${status}"

