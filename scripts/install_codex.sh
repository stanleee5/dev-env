#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

setup_statusline() {
    local home="${CODEX_HOME:-$(get_base_dir)/.codex}"
    local template="$CONFIG_DIR/codex/config.toml"
    mkdir -p "$home"
    if [[ ! -s "$home/config.toml" ]]; then
        (umask 077; cat "$template" > "$home/config.toml")
    elif ! cmp -s "$template" "$home/config.toml"; then
        if python3 -I "$CONFIG_DIR/codex/statusline.py" "$home/config.toml" check 2>/dev/null; then
            return 0
        fi
        # Only existing custom configs need a comment-preserving TOML editor.
        setup_tool_paths
        if ! command_exists uv; then bash "$SCRIPTS_DIR/install_uv.sh"; fi
        uv run --no-project --isolated --with tomlkit==0.13.3 \
            python -I "$CONFIG_DIR/codex/statusline.py" "$home/config.toml" apply
    fi
}

main() {
    if ! is_docker; then enable_local_bin; fi
    if command_exists codex; then
        log "Codex CLI already installed."
    elif is_docker; then
        # Keep the executable outside the mounted workspace.
        run_privileged npm install -g @openai/codex
    else
        curl -fsSL https://chatgpt.com/codex/install.sh |
            CODEX_INSTALL_DIR="$(get_base_dir)/.local/bin" sh
    fi

    local version
    version=$(codex --version)
    setup_statusline
    log_success "$version"
}

main "$@"
