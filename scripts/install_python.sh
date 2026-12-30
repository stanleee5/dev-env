#!/bin/bash
# Compatibility entry point. Never change the caller's Python environment.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"
exec bash "$SCRIPTS_DIR/install_monitoring.sh"
