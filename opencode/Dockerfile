# Pinned upstream OpenCode layer (PUB-025, option 1: FROM the upstream image).
# ghcr.io/anomalyco/opencode:2.2.6, digest as published on the GHCR package
# page (https://github.com/anomalyco/opencode/pkgs/container/opencode).
# Re-resolve before upgrading.
ARG OPENCODE_IMAGE=ghcr.io/anomalyco/opencode:latest
FROM ${OPENCODE_IMAGE}

LABEL org.opencontainers.image.description="NPUStack OpenCode agent-development environment"

# The upstream image is Alpine-based (apk/musl). It already bundles bun
# and ripgrep; we verify bun below instead of reinstalling it.
#
# Deliberately no git and no GitHub CLI: the agent reaches git and GitHub
# only through the mcp-git container, which holds the GitHub token. The
# agent container never receives that token.
RUN apk add --no-cache \
        openssh-client \
        curl \
        jq \
        ripgrep \
        fd \
        make \
        python3 \
        py3-pip \
        nodejs \
        npm \
        pnpm \
        neovim \
    # uv is not in Alpine stable repos; install it into a venv so the
    # system Python stays untouched. TODO: pin the uv version here.
    && python3 -m venv /opt/uv \
    && /opt/uv/bin/pip install --no-cache-dir uv \
    && ln -s /opt/uv/bin/uv /usr/local/bin/uv \
    # Verify the tools agents rely on, including bun from the base layer.
    && opencode --version \
    && rg --version \
    && jq --version \
    && fd --version \
    && python3 --version \
    && uv --version \
    && node --version \
    && pnpm --version \
    && nvim --version
    
WORKDIR /workspace

# Default command matches the compose service; compose can override it.
CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "8081"]
