# OpenCode Agent-Dev Container

`Dockerfile` in this directory builds the OpenCode agent-development
image used by the `opencode` service in the root `compose.yaml`. It is
one of the source-built images in this repo, alongside the FastFlowLM
container in `../fastflowlm/` and the unified git container in
`../mcp-server-git/`.

## Approach

Option 1: the image is based **on** the pinned upstream OpenCode image
(`ghcr.io/anomalyco/opencode`) and layers agent tooling on top,
instead of reinstalling OpenCode on a clean base.

- Base: `ghcr.io/anomalyco/opencode:2.2.6` pinned by tag + digest
  (see the `OPENCODE_IMAGE` build arg in the Dockerfile). Re-resolve
  the digest from the GHCR package page before upgrading.
- The upstream image is **Alpine-based** (`apk`/musl).

## Tools

Installed via `apk` (all agent-beneficial):

`ssh` (openssh-client), `curl`, `jq`, `ripgrep`, `fd`, `make`,
`python3` + `uv` (pip venv — `uv` is not in Alpine stable repos),
`nodejs` + `npm` + `pnpm`, `neovim`.

Intentionally not installed:

- `git` and `gh` (github-cli) — git and GitHub are reachable only
  through the `mcp-git` container's MCP endpoints. This keeps the GitHub
  token out of the agent container. See `../mcp-server-git/README.md`.
- `podman`, `docker` — no container engine inside the agent container.

Because git is absent, OpenCode's git-backed snapshots are disabled in
`config/opencode.json` (`"snapshots": false`). Undo/revert is therefore
unavailable; use the git MCP tools to inspect and change repository
state.

## Git and GitHub access

OpenCode connects to two remote MCP servers on the internal
`cross_container` network:

| Name | URL | Purpose |
|---|---|---|
| `git` | `http://mcp-git:8082/mcp` | local git tools |
| `github` | `http://mcp-git:8083/` | GitHub API tools |

Neither entry contains a token. The `mcp-git` container injects the PAT
into GitHub requests after they leave the agent container.

## Building and running

```bash
podman build -t npustack-opencode-dev ./opencode
# or: docker build -t npustack-opencode-dev ./opencode

podman compose up -d opencode
```

The root `compose.yaml` builds this image for the `opencode` service,
mounts the shared `opencode_workspace` volume at `/workspace`, mounts
`./config/opencode.json` as the OpenCode config, and persists
`data/opencode-share`.

Ensure githooks are activated to apply patches if applicable.

## Configuration

`../config/opencode.json` points OpenCode at the local FastFlowLM
OpenAI-compatible endpoint (`http://fastflowlm:52625/v1`) and at the two
MCP servers above. Verify it against the OpenCode v2 config schema before
relying on it — API keys come from the environment (`config/opencode.env`),
never from the repo (PUB-012).

This container needs **no NPU devices**: it talks HTTP-only to the
FastFlowLM service, so `/dev/accel*` stays in the FastFlowLM container.

