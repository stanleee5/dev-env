#!/bin/bash
# ==============================================================================
# Claude Code Setup Script
#
# This script installs and configures Claude Code with statusline.
# ==============================================================================

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

CLAUDE_DIR="$(get_base_dir)/.claude"
readonly CLAUDE_DIR

install_claude_code() {
    log "Installing Claude Code..."

    if command -v claude >/dev/null 2>&1; then
        log "Claude Code already installed."
    else
        if command -v npm >/dev/null 2>&1; then
            log "Installing via npm..."
            npm install -g @anthropic-ai/claude-code
        else
            log "npm not found, trying native installer..."
            curl -fsSL https://claude.ai/install.sh | bash
        fi
        log_success "Claude Code installed."
    fi
}

setup_statusline() {
    log "Configuring Claude Code statusline..."

    local scripts_dir="${CLAUDE_DIR}/scripts"
    mkdir -p "$scripts_dir"

    cp -f "$CONFIG_DIR/claude/statusline.sh" "$scripts_dir/statusline.sh"
    chmod +x "$scripts_dir/statusline.sh"

    # Register statusline in Claude Code settings.json
    local settings_file="${CLAUDE_DIR}/settings.json"
    local statusline_cmd="${scripts_dir}/statusline.sh"

    local current='{}' merged
    if [[ -s "$settings_file" ]]; then
        current=$(cat "$settings_file")
    fi
    merged=$(jq -e --arg cmd "$statusline_cmd" \
        '.statusLine = {"type":"command","command":$cmd,"refreshInterval":1}' <<< "$current")
    printf '%s\n' "$merged" > "$settings_file"

    log_success "Claude Code statusline configured."
}

main() {
    log "Starting Claude Code setup..."
    if ! is_docker; then enable_local_bin; fi
    install_claude_code
    claude --version
    setup_statusline
    log_success "Claude Code setup completed!"
}

main "$@"
