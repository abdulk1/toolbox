# syntax=docker/dockerfile:1.7
#
# Platform engineering toolbox — targets EKS workflows.
# Builds for linux/amd64 and linux/arm64.

ARG BASE_IMAGE=mcr.microsoft.com/devcontainers/base:ubuntu-24.04
FROM ${BASE_IMAGE}

# ---- Pinned tool versions (bump these intentionally) ----------------------
ARG KUBECTL_VERSION=1.31.2
ARG HELM_VERSION=3.16.2
ARG KUSTOMIZE_VERSION=5.5.0
ARG K9S_VERSION=0.32.5
ARG STERN_VERSION=1.30.0
ARG KUBESEAL_VERSION=0.27.1
ARG EKSCTL_VERSION=0.193.0
ARG TERRAGRUNT_VERSION=0.68.4
ARG COSIGN_VERSION=2.4.1
ARG ARGOCD_VERSION=2.13.0
ARG YQ_VERSION=4.44.3
ARG SOPS_VERSION=3.9.1
ARG AWSCLI_VERSION=2.17.52

ARG TARGETARCH
ARG TARGETOS=linux

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ---- Base packages --------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        age \
        bash-completion \
        bind9-dnsutils \
        ca-certificates \
        curl \
        direnv \
        dnsutils \
        fzf \
        gnupg \
        httpie \
        jq \
        less \
        lsb-release \
        make \
        netcat-openbsd \
        openssh-client \
        pipx \
        pre-commit \
        python3 \
        python3-pip \
        ripgrep \
        software-properties-common \
        tmux \
        traceroute \
        tree \
        unzip \
        vim \
        wget \
    && rm -rf /var/lib/apt/lists/*

# ---- HashiCorp repo (terraform, vault) -----------------------------------
RUN curl -fsSL https://apt.releases.hashicorp.com/gpg \
        | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
        > /etc/apt/sources.list.d/hashicorp.list \
 && apt-get update && apt-get install -y --no-install-recommends \
        terraform \
        vault \
    && setcap -r /usr/bin/vault || true \
    && rm -rf /var/lib/apt/lists/*

# ---- GitHub CLI repo ------------------------------------------------------
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        | gpg --dearmor -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# ---- Docker CLI (daemon comes from host via socket mount) ----------------
RUN install -m 0755 -d /etc/apt/keyrings \
 && curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
        | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
 && chmod a+r /etc/apt/keyrings/docker.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
        > /etc/apt/sources.list.d/docker.list \
 && apt-get update && apt-get install -y --no-install-recommends \
        docker-ce-cli \
        docker-buildx-plugin \
        docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

# ---- Trivy ----------------------------------------------------------------
RUN curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key \
        | gpg --dearmor -o /usr/share/keyrings/trivy.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
        > /etc/apt/sources.list.d/trivy.list \
 && apt-get update && apt-get install -y --no-install-recommends trivy \
    && rm -rf /var/lib/apt/lists/*

# ---- kubectl --------------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/kubectl \
        "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/${TARGETOS}/${TARGETARCH}/kubectl" \
 && chmod +x /usr/local/bin/kubectl

# ---- helm -----------------------------------------------------------------
RUN curl -fsSL "https://get.helm.sh/helm-v${HELM_VERSION}-${TARGETOS}-${TARGETARCH}.tar.gz" \
        | tar -xz -C /tmp \
 && mv /tmp/${TARGETOS}-${TARGETARCH}/helm /usr/local/bin/helm \
 && rm -rf /tmp/${TARGETOS}-${TARGETARCH}

# ---- kustomize ------------------------------------------------------------
RUN curl -fsSL "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv${KUSTOMIZE_VERSION}/kustomize_v${KUSTOMIZE_VERSION}_${TARGETOS}_${TARGETARCH}.tar.gz" \
        | tar -xz -C /usr/local/bin

# ---- k9s ------------------------------------------------------------------
RUN curl -fsSL "https://github.com/derailed/k9s/releases/download/v${K9S_VERSION}/k9s_Linux_${TARGETARCH}.tar.gz" \
        | tar -xz -C /tmp k9s \
 && mv /tmp/k9s /usr/local/bin/k9s

# ---- stern ----------------------------------------------------------------
RUN curl -fsSL "https://github.com/stern/stern/releases/download/v${STERN_VERSION}/stern_${STERN_VERSION}_${TARGETOS}_${TARGETARCH}.tar.gz" \
        | tar -xz -C /tmp stern \
 && mv /tmp/stern /usr/local/bin/stern

# ---- kubeseal -------------------------------------------------------------
RUN curl -fsSL "https://github.com/bitnami-labs/sealed-secrets/releases/download/v${KUBESEAL_VERSION}/kubeseal-${KUBESEAL_VERSION}-${TARGETOS}-${TARGETARCH}.tar.gz" \
        | tar -xz -C /tmp kubeseal \
 && mv /tmp/kubeseal /usr/local/bin/kubeseal

# ---- kubectx / kubens -----------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/kubectx \
        https://raw.githubusercontent.com/ahmetb/kubectx/master/kubectx \
 && curl -fsSL -o /usr/local/bin/kubens \
        https://raw.githubusercontent.com/ahmetb/kubectx/master/kubens \
 && chmod +x /usr/local/bin/kubectx /usr/local/bin/kubens

# ---- AWS CLI v2 -----------------------------------------------------------
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) awscli_arch=x86_64 ;; \
        arm64) awscli_arch=aarch64 ;; \
        *) echo "unsupported arch: ${TARGETARCH}"; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/awscliv2.zip \
        "https://awscli.amazonaws.com/awscli-exe-linux-${awscli_arch}-${AWSCLI_VERSION}.zip"; \
    unzip -q /tmp/awscliv2.zip -d /tmp; \
    /tmp/aws/install; \
    rm -rf /tmp/aws /tmp/awscliv2.zip

# ---- eksctl ---------------------------------------------------------------
RUN curl -fsSL "https://github.com/eksctl-io/eksctl/releases/download/v${EKSCTL_VERSION}/eksctl_${TARGETOS}_${TARGETARCH}.tar.gz" \
        | tar -xz -C /tmp eksctl \
 && mv /tmp/eksctl /usr/local/bin/eksctl

# ---- terragrunt -----------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/terragrunt \
        "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_${TARGETOS}_${TARGETARCH}" \
 && chmod +x /usr/local/bin/terragrunt

# ---- cosign ---------------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/cosign \
        "https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION}/cosign-${TARGETOS}-${TARGETARCH}" \
 && chmod +x /usr/local/bin/cosign

# ---- syft -----------------------------------------------------------------
RUN curl -fsSL https://raw.githubusercontent.com/anchore/syft/main/install.sh \
        | sh -s -- -b /usr/local/bin

# ---- argocd CLI -----------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/argocd \
        "https://github.com/argoproj/argo-cd/releases/download/v${ARGOCD_VERSION}/argocd-${TARGETOS}-${TARGETARCH}" \
 && chmod +x /usr/local/bin/argocd

# ---- yq (Mike Farah) ------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/yq \
        "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_${TARGETOS}_${TARGETARCH}" \
 && chmod +x /usr/local/bin/yq

# ---- sops -----------------------------------------------------------------
RUN curl -fsSL -o /usr/local/bin/sops \
        "https://github.com/getsops/sops/releases/download/v${SOPS_VERSION}/sops-v${SOPS_VERSION}.${TARGETOS}.${TARGETARCH}" \
 && chmod +x /usr/local/bin/sops

# ---- Shell completions and aliases ---------------------------------------
RUN set -eux; \
    mkdir -p /etc/bash_completion.d; \
    kubectl completion bash > /etc/bash_completion.d/kubectl; \
    helm completion bash > /etc/bash_completion.d/helm; \
    eksctl completion bash > /etc/bash_completion.d/eksctl; \
    gh completion -s bash > /etc/bash_completion.d/gh; \
    argocd completion bash > /etc/bash_completion.d/argocd 2>/dev/null || true

# Drop a global profile snippet for convenience.
RUN cat > /etc/profile.d/toolbox.sh <<'EOF'
# Toolbox defaults
export EDITOR=${EDITOR:-vim}
export PAGER=${PAGER:-less}
alias k=kubectl
complete -o default -F __start_kubectl k 2>/dev/null || true
eval "$(direnv hook bash)" 2>/dev/null || true
EOF

USER vscode
WORKDIR /workspaces

# Make sure pipx-installed user binaries are on PATH for the vscode user.
ENV PATH=/home/vscode/.local/bin:${PATH}
RUN pipx ensurepath || true

CMD ["sleep", "infinity"]
