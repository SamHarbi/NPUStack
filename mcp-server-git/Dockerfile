# Unified git container for NPUStack.
#
# One container serves three MCP endpoints over the internal compose network:
#   :8082  general-purpose git MCP server (mcp-server-git)
#   :8083  GitHub's official MCP server, fronted by Caddy
#   :8085  repository-cloning MCP server
#
# Caddy injects the GitHub token inside this container, so the agent
# container never receives it. There is no custom router: each upstream
# server keeps its own port and protocol.

# GitHub's official MCP server is published as a static Go binary.
FROM ghcr.io/github/github-mcp-server:v2.3.0 AS github-mcp

# Caddy is also a static Go binary; copy it into the Debian runtime below.
FROM caddy:2.11.9-alpine AS caddy

FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

LABEL org.opencontainers.image.description="NPUStack unified git, GitHub, and clone MCP server"

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
        tini && \
    rm -rf /var/lib/apt/lists/*

COPY --from=github-mcp /server/github-mcp-server /usr/local/bin/github-mcp-server
COPY --from=caddy /usr/bin/caddy /usr/local/bin/caddy

# Pin the git MCP server so rebuilds are reproducible.
RUN uv pip install --system --no-cache "mcp-server-git==2026.11.18"

COPY external/only-git-clone-mcp/requirements.txt /opt/clone-mcp/requirements.txt
RUN uv venv --python 3.12 /opt/clone-mcp-venv && \
    uv pip install --python /opt/clone-mcp-venv/bin/python \
        -r /opt/clone-mcp/requirements.txt
COPY external/only-git-clone-mcp/git_clone.py \
     external/only-git-clone-mcp/mcp_git_server.py /opt/clone-mcp/

COPY Caddyfile /etc/caddy/Caddyfile
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh

WORKDIR /workspace

ENV HOST=0.0.0.0 \
    PORT=8082 \
    HOME=/tmp \
    XDG_CONFIG_HOME=/tmp/.config \
    XDG_DATA_HOME=/tmp/.local/share \
    PYTHONDONTWRITEBYTECODE=1

EXPOSE 8082 8083 8085

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]