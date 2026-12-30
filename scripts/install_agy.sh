#!/bin/bash
# ==============================================================================
# Antigravity CLI (agy) Setup Script
#
# This script installs and configures the Antigravity CLI with statusline.
# ==============================================================================

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

AGY_DIR="$(get_base_dir)/.gemini/antigravity-cli"
readonly AGY_DIR
if is_docker; then
    # Outside /workspace so the binary survives a volume mounted there.
    readonly AGY_BIN_DIR="/usr/local/bin"
else
    readonly AGY_BIN_DIR="$HOME/.local/bin"
fi

install_agy() {
    log "Installing Antigravity CLI..."

    if command_exists agy || [[ -x "$AGY_BIN_DIR/agy" ]]; then
        log "Antigravity CLI already installed."
    else
        # Throwaway HOME: the installer would otherwise edit the shell rcs, putting
        # its directory ahead of conda/venv on PATH and deleting `agy` aliases.
        local tmp_home
        tmp_home=$(mktemp -d)
        curl -fsSL https://antigravity.google/cli/install.sh \
            | HOME="$tmp_home" bash -s -- --dir "$AGY_BIN_DIR" >/dev/null
        rm -rf "$tmp_home"
        log_success "Antigravity CLI installed."
    fi

    agy --version
}

setup_statusline() {
    log "Configuring Antigravity CLI statusline..."

    local cmd
    for cmd in jq python3; do
        if ! command_exists "$cmd"; then
            log_error "$cmd is required for the statusline setup"
            return 1
        fi
    done

    local statusline="${AGY_DIR}/statusline.py"
    local settings_file="${AGY_DIR}/settings.json"
    mkdir -p "$AGY_DIR"
    cp -f "$CONFIG_DIR/agy/statusline.py" "$statusline"

    # Merge into existing settings; invalid JSON aborts before the file is touched.
    local current='{}' merged
    if [[ -s "$settings_file" ]]; then
        current=$(cat "$settings_file")
    fi
    merged=$(jq -e --arg cmd "python3 -I \"$statusline\"" \
        '.statusLine = ((.statusLine // {}) + {"type": "command", "command": $cmd, "enabled": true})' \
        <<< "$current")
    printf '%s\n' "$merged" > "$settings_file"

    log_success "Antigravity CLI statusline configured."
}

main() {
    log "Starting Antigravity CLI setup..."
    if ! is_docker; then enable_local_bin; fi
    install_agy
    setup_statusline
    log_success "Antigravity CLI setup completed!"
}

main "$@"
