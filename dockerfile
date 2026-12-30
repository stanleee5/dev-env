ARG BASE_IMAGE=ubuntu:20.04
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Seoul \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    TERM=xterm-256color \
    COLORTERM=truecolor \
    DOCKER_BUILD=true \
    ZDOTDIR=/workspace \
    HOME=/workspace \
    XDG_CONFIG_HOME=/workspace/.config \
    XDG_DATA_HOME=/workspace/.local/share \
    XDG_CACHE_HOME=/workspace/.cache
WORKDIR /workspace

COPY config/apt-packages.txt /workspace/setups/config/
# Swap apt mirror to a Korean mirror. archive.ubuntu.com is unreachable on
# port 80 from some build environments. KAIST also mirrors Ubuntu Ports (ARM64).
RUN for f in /etc/apt/sources.list /etc/apt/sources.list.d/ubuntu.sources; do \
        if [ -f "$f" ]; then sed -i \
            -e 's|https\?://ports\.ubuntu\.com/ubuntu-ports/\?|http://ftp.kaist.ac.kr/ubuntu-ports/|g' \
            -e 's|https\?://archive\.ubuntu\.com/ubuntu/\?|http://mirror.kakao.com/ubuntu/|g' \
            -e 's|https\?://security\.ubuntu\.com/ubuntu/\?|http://mirror.kakao.com/ubuntu/|g' \
            -e 's|https\?://[a-z]\{2\}\.archive\.ubuntu\.com/ubuntu/\?|http://mirror.kakao.com/ubuntu/|g' \
            "$f"; fi; \
    done && \
    apt-get update -y && \
    { apt-cache show btop >/dev/null 2>&1 && skip='^$' || skip='^btop$'; \
      grep -Ev "^[[:space:]]*(#|$)|$skip" /workspace/setups/config/apt-packages.txt; } | \
    xargs apt-get install -y --no-install-recommends \
    && ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime \
    && echo "Asia/Seoul" > /etc/timezone \
    && mkdir -p /etc/sudoers.d \
    && rm -rf /var/lib/apt/lists/*

# Common utilities (used by all scripts)
COPY scripts/utils.sh /workspace/setups/scripts/

# Tmux
COPY config/tmux.conf /workspace/setups/config/
COPY scripts/install_tmux.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_tmux.sh

# Zsh
COPY config/shell /workspace/setups/config/shell
COPY scripts/install_zsh.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_zsh.sh

ENV SHELL=/usr/bin/zsh

# Antigravity's statusline only needs the Python standard library.
RUN if ! command -v python3 >/dev/null 2>&1; then \
        apt-get update -y && apt-get install -y --no-install-recommends python3 && \
        rm -rf /var/lib/apt/lists/*; \
    fi

# Keep isolated tools and their interpreters outside the mounted home.
ENV UV_TOOL_BIN_DIR=/usr/local/bin \
    UV_TOOL_DIR=/opt/dev-env/tools \
    UV_PYTHON_INSTALL_DIR=/opt/dev-env/python
COPY scripts/install_uv.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_uv.sh

COPY config/requirements.txt /workspace/setups/config/
COPY scripts/install_monitoring.sh scripts/install_python.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_monitoring.sh

ARG NODE_MAJOR=24
COPY scripts/install_node.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,mode=0444,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_node.sh

# Neovim
COPY config/nvim /workspace/setups/config/nvim
COPY scripts/install_nvim.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_nvim.sh
ENV PATH="/workspace/nvim/bin:${PATH}"

# Claude Code + statusline
COPY config/claude /workspace/setups/config/claude
COPY scripts/install_claude.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_claude.sh
ENV PATH="/workspace/.claude/bin:${PATH}"

# Antigravity CLI (agy) + statusline
COPY config/agy /workspace/setups/config/agy
COPY scripts/install_agy.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    bash /workspace/setups/scripts/install_agy.sh

# Codex CLI
COPY config/codex /workspace/setups/config/codex
COPY scripts/install_codex.sh /workspace/setups/scripts/
RUN --mount=type=secret,id=ca_bundle,target=/etc/ssl/certs/ca-certificates.crt \
    --mount=type=tmpfs,target=/workspace/.codex/tmp \
    bash /workspace/setups/scripts/install_codex.sh

COPY scripts/install_agents.sh /workspace/setups/scripts/
CMD ["sleep", "infinity"]
