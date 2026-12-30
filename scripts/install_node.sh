#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

if ! node_available; then
    if is_docker; then
        setup=$(mktemp)
        trap 'rm -f "$setup"' EXIT
        curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR:-24}.x" -o "$setup"
        run_privileged bash "$setup"
        run_privileged apt-get install -y --no-install-recommends nodejs
        rm -rf /var/lib/apt/lists/*
    else
        export NVM_DIR="${NVM_DIR:-$(get_base_dir)/.nvm}"
        if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then
            mkdir -p "$NVM_DIR"
            curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.0/install.sh | PROFILE=/dev/null bash
        fi
        add_block_to_shell_configs "export NVM_DIR=\"$NVM_DIR\"
[ -s \"\$NVM_DIR/nvm.sh\" ] && . \"\$NVM_DIR/nvm.sh\"" 'NVM_DIR/nvm.sh'
        # shellcheck source=/dev/null
        source "$NVM_DIR/nvm.sh"
        nvm install "${NODE_MAJOR:-24}"
    fi
fi
node_available
node --version
npm --version
