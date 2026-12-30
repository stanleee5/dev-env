#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/utils.sh"

if [[ $# -eq 0 ]]; then
    set -- zsh tmux monitoring nvim agents
fi
# Reject typos before modifying anything.
for tool in "$@"; do
    case "$tool" in
        zsh|tmux|monitoring|node|uv|nvim|agents|claude|agy|codex) ;;
        *) log_error "Unknown installer: $tool"; exit 2 ;;
    esac
done
for tool in "$@"; do
    bash "$SCRIPTS_DIR/install_$tool.sh"
done
log_success "Installation complete. Start a new shell before running scripts/verify.sh."
