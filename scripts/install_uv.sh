#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

setup_tool_paths
if ! command_exists uv; then
    curl -fsSL https://astral.sh/uv/install.sh | UV_UNMANAGED_INSTALL="$UV_TOOL_BIN_DIR" sh
fi
uv --version
