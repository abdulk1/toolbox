# Platform Engineering Toolbox

A devcontainer image for the platform engineering team. Targeted at EKS workflows.

## What's inside

**Kubernetes** — `kubectl`, `helm`, `kustomize`, `kubectx`, `kubens`, `k9s`, `stern`, `kubeseal`, `argocd`

**AWS / IaC** — `aws` (v2), `eksctl`, `terraform`, `terragrunt`, `vault`

**Supply-chain & security** — `trivy`, `cosign`, `syft`, `sops`, `age`

**Containers** — `docker` CLI, `buildx`, `compose` (daemon comes from the host via socket mount)

**Glue** — `gh`, `pre-commit`, `jq`, `yq`, `ripgrep`, `fzf`, `direnv`, `httpie`, `tmux`, `make`, `python3` + `pipx`

## Use as a devcontainer

Open this folder in VS Code (or any devcontainer-aware client) and reopen in container. The config mounts:

- `~/.aws` — AWS credentials/config
- `~/.kube` — kubeconfig
- `~/.ssh` — read-only, for git over SSH
- `/var/run/docker.sock` — host Docker daemon

## Build & push the image

```sh
# Multi-arch build for the team registry
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t <your-registry>/platform-toolbox:<tag> \
  --push .
```

## Bumping tool versions

All tool versions are `ARG`s at the top of the `Dockerfile`. Edit and rebuild.

## Tools not included (add if needed)

- Service mesh CLIs (`istioctl`, `linkerd`)
- `ansible`, `pulumi`, `opentofu`
- Other cloud CLIs (`gcloud`, `az`)
- Language runtimes beyond Python (Node, Go)
- `flux` CLI — swap in if you use Flux instead of Argo
