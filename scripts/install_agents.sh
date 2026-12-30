#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

for cmd in curl jq python3; do
    command_exists "$cmd" || { log_error "Missing dependency: $cmd"; exit 1; }
done

for agent in claude agy codex; do
    bash "$SCRIPTS_DIR/install_${agent}.sh"
done
