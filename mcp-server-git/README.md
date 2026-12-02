# mcp-git — unified git, GitHub, and clone MCP container

`mcp-git` is the only container in NPUStack that has git and a GitHub
token. The OpenCode agent container has neither, so the agent can touch
git and GitHub only through MCP over the internal compose network.

The image is built from this directory and run by the `mcp-git` service
in the root `compose.yaml`.

## Endpoints

| Port | Listener | Purpose |
|---|---|---|
| `8082` | `mcp-server-git` | General-purpose git MCP server, endpoint `/mcp` |
| `8083` | Caddy | GitHub's official MCP server, token injected locally |
| `8084` | `github-mcp-server` | Raw GitHub MCP server, loopback-only inside the container |
| `8085` | `only-git-clone-mcp` | Clone repositories into the shared workspace, endpoint `/mcp` |

`8082`, `8083`, and `8085` are exposed on the internal `cross_container`
network. They are not published to the host, so no other machine can reach
them.

The three MCP servers are independent processes. Caddy only fronts the
GitHub server to inject its authorization header. Each MCP server speaks
the standard MCP Streamable HTTP transport on its own port.

## Why Caddy

GitHub's official MCP server does not read
`GITHUB_PERSONAL_ACCESS_TOKEN` in HTTP mode. It authenticates each request
from the `Authorization` header, so the client would normally have to send
the token. That would put the PAT back into the agent container.

Instead the raw GitHub MCP server binds only to `127.0.0.1:8084`, and
Caddy listens on `0.0.0.0:8083`, proxies to it, and adds
`Authorization: Bearer $GITHUB_PERSONAL_ACCESS_TOKEN` inside this
container. OpenCode sees an unauthenticated internal endpoint and never
sees the token. Caddy is a standard reverse proxy, not a custom protocol
adapter.

The relevant files are [`Caddyfile`](./Caddyfile) and
[`entrypoint.sh`](./entrypoint.sh).

## Workspace

The `opencode_workspace` volume is mounted at `/workspace` in both the
`opencode` and `mcp-git` containers.

The clone MCP server writes repositories into the shared `/workspace`
volume at `/workspace/<owner>/<name>`. It supports public clones without a
token and private clones using `GITHUB_PERSONAL_ACCESS_TOKEN`. Private
repository access is limited by the token's permissions and repository
selection.

## Secrets

Only `config/git.env` is mounted here. It contains:

- `GITHUB_PERSONAL_ACCESS_TOKEN` — used by the GitHub MCP server through
  Caddy and by the clone MCP server for private repository clones. If it is
  empty, GitHub MCP is disabled and only public repositories can be cloned.
- Optional `GIT_AUTHOR_*` / `GIT_COMMITTER_*` variables for commits made
  through the git MCP server.

`config/opencode.env` is mounted only into the OpenCode container and is
never visible here. See [`../config/git.env.example`](../config/git.env.example).

## Tools

`mcp-server-git` provides local repository tools (status, diff, log,
branch, checkout, merge, add, commit, reset, show, remote). It does not
clone, fetch, pull or push. Remote GitHub operations (repositories,
issues, pull requests, actions, and so on) go through GitHub's official
MCP server on `8083`. The `clone_repository` tool from
`only-git-clone-mcp` is available on `8085`.

The clone server source is a private Git submodule. Clone NPUStack with
recursive submodules and make sure your GitHub credentials can read
`SamHarbi/only-git-clone-mcp`. The image build workflow also needs a
`SUBMODULES_TOKEN` repository secret with read-only Contents access to that
repository so its recursive checkout can initialize the submodule.

## Build and run

```bash
podman build -t npustack-mcp-git ./mcp-server-git
# or: docker build -t npustack-mcp-git ./mcp-server-git

podman compose up -d mcp-git
podman compose logs -f mcp-git
```

The container runs as `1000:1000` with a read-only root filesystem,
`cap_drop: ALL`, `no-new-privileges`, and a `/tmp` tmpfs. `tini` supervises
the processes; if any child exits, the whole container stops and restarts
as a unit.