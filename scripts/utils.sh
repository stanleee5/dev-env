#!/bin/bash
# ==============================================================================
# Bash Utilities Library
#
# This file provides common utility functions for setup scripts including:
#   - Logging functions (log, log_success, log_warning, log_error)
#   - Environment detection (Docker, root, sudo, user)
#   - Shell config management (add_block_to_shell_configs)
#   - Privileged execution helper (run_privileged)
#   - User interaction (confirm prompts)
#
# This file is designed to be sourced by other scripts.
# ==============================================================================

# Prevent multiple sourcing
if [[ "${BASH_UTILS_LOADED:-}" == "true" ]]; then
    return 0
fi
readonly BASH_UTILS_LOADED=true

# Error handling (applied to all scripts that source this file)
set -euo pipefail

# Configuration
LOG_FILE="${LOG_FILE:-/tmp/setup.log}"
mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || true
# Built as root but usually run as a non-root uid, so the build's root-owned log
# makes tee fail -- and every log function pipes into tee under `set -e`, which
# kills re-runs on a live machine at the first log line. Note `2>/dev/null` must
# precede the append, or the shell reports the failure before stderr is silenced.
: 2>/dev/null >>"$LOG_FILE" || LOG_FILE="/tmp/setup-$(id -u).log"
readonly LOG_FILE

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

# Node and uv may otherwise ignore the system bundle mounted by BuildKit.
if [[ "${DOCKER_BUILD:-}" == true ]]; then
    export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt
    export UV_SYSTEM_CERTS=true
fi

# Environment Detection
detect_environment() {
    if [[ "${DOCKER_BUILD:-}" == "true" ]]; then
        echo "docker"
    elif [[ "$(id -u)" -eq 0 ]]; then
        echo "root"
    elif command -v sudo >/dev/null 2>&1; then
        echo "sudo"
    else
        echo "user"
    fi
}

# Check if running in Docker
is_docker() {
    [[ "$(detect_environment)" == "docker" ]]
}

# Get Docker-aware base directory
get_base_dir() {
    if is_docker; then
        echo "/workspace"
    else
        echo "$HOME"
    fi
}

# Check if running in non-interactive environment
is_non_interactive() {
    [[ "${CI:-false}" == "true" ]] || \
    is_docker || \
    [[ "${DEBIAN_FRONTEND:-}" == "noninteractive" ]] || \
    [[ ! -t 0 ]]
}

# Logging functions
log() {
    echo -e "${BLUE}[$(date '+%H:%M:%S')]${NC} $*" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}✓ $*${NC}" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}⚠ $*${NC}" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}✗ $*${NC}" | tee -a "$LOG_FILE"
}

# ERR trap (defined after logging functions)
trap 'log_error "Script failed at line ${LINENO}"' ERR

# Directory constants (repo layout: setups/{scripts,config}/)
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETUP_DIR="$(dirname "$SCRIPTS_DIR")"
CONFIG_DIR="$SETUP_DIR/config"
# shellcheck disable=SC2034 # used by the sourcing installers
readonly SCRIPTS_DIR SETUP_DIR CONFIG_DIR

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Confirm with user - auto-accepts in non-interactive mode
confirm() {
    local message="$1"
    local default="${2:-N}"
    local prompt="(y/N)"
    [[ "$default" == "Y" ]] && prompt="(Y/n)"
    
    # Auto-accept in non-interactive environments
    if is_non_interactive; then
        if [[ "$default" == "Y" ]]; then
            log "$message $prompt: Y (auto-accepted)"
            return 0
        else
            log "$message $prompt: N (auto-declined)"
            return 1
        fi
    fi
    
    # Interactive mode
    read -p "$message $prompt: " -n 1 -r
    echo
    if [[ "$default" == "Y" ]]; then
        [[ ! ${REPLY:-} =~ ^[Nn]$ ]]
    else
        [[ ${REPLY:-} =~ ^[Yy]$ ]]
    fi
}

# Get shell config files - Docker-aware
get_shell_configs() {
    local base_dir
    base_dir=$(get_base_dir)
    local configs_found=()
    
    # Check for .zshrc first (preferred)
    if [[ -f "$base_dir/.zshrc" ]]; then
        configs_found+=("$base_dir/.zshrc")
    fi
    
    # Check for .bashrc
    if [[ -f "$base_dir/.bashrc" ]]; then
        configs_found+=("$base_dir/.bashrc")
    fi
    
    # Match the login shell on a fresh host.
    if [[ ${#configs_found[@]} -eq 0 ]]; then
        case "${SHELL:-}" in
            */bash|bash) configs_found=("$base_dir/.bashrc") ;;
            *) configs_found=("$base_dir/.zshrc") ;;
        esac
    fi
    
    printf '%s\n' "${configs_found[@]}"
}

# Add block to shell configs (handles both single lines and multi-line blocks)
add_block_to_shell_configs() {
    local block="$1"
    local check_pattern="${2:-$block}"  # Use block itself as pattern if not provided
    local config_file

    while IFS= read -r config_file; do
        if [[ ! -f "$config_file" ]] || ! grep -qF -- "$check_pattern" "$config_file"; then
            log "Adding configuration to $config_file"
            printf '\n%s\n' "$block" >> "$config_file"
        else
            log "Configuration already exists in $config_file"
        fi
    done < <(get_shell_configs)
}

# Execute privileged commands
run_privileged() {
    local env
    env=$(detect_environment)
    
    case "$env" in
        "docker"|"root")
            "$@"
            ;;
        "sudo")
            if sudo -n true 2>/dev/null; then
                sudo "$@"
            else
                if is_non_interactive; then
                    log_error "Cannot prompt for sudo password in non-interactive mode"
                    return 1
                fi
                echo "Administrator privileges required for: $*"
                sudo "$@"
            fi
            ;;
        "user")
            log_error "No sufficient privileges to execute: $*"
            log_error "Please run as root or install sudo"
            return 1
            ;;
    esac
}

# BSD sed needs an explicit empty backup suffix, GNU sed does not.
edit_in_place() {
    if [[ "$(uname -s)" == Darwin ]]; then
        sed -i '' "$@"
    else
        sed -i "$@"
    fi
}

# Keep ~/.local/bin available to subsequent installers and future shells.
enable_local_bin() {
    local bin_dir
    bin_dir="$(get_base_dir)/.local/bin"
    case ":$PATH:" in
        *":$bin_dir:"*) return 0 ;;
    esac
    export PATH="$bin_dir:$PATH"
    # shellcheck disable=SC2016
    add_block_to_shell_configs 'export PATH="$HOME/.local/bin:$PATH"'
}

setup_tool_paths() {
    if is_docker; then
        export UV_TOOL_BIN_DIR=/usr/local/bin UV_TOOL_DIR=/opt/dev-env/tools
        export UV_PYTHON_INSTALL_DIR=/opt/dev-env/python
    else
        enable_local_bin
        UV_TOOL_BIN_DIR="$(get_base_dir)/.local/bin"
        export UV_TOOL_BIN_DIR
    fi
}

install_uv_tool() {
    local tool="$1"
    setup_tool_paths
    local executable
    executable=$(command -v "$tool" || true)
    if [[ -z "$executable" || ( -n "${VIRTUAL_ENV:-}" && "$executable" == "$VIRTUAL_ENV/"* ) ]]; then
        if ! command_exists uv; then
            bash "$SCRIPTS_DIR/install_uv.sh"
        fi
        # Ignore project .python-version files and active virtual environments.
        if [[ ! -x "$UV_TOOL_BIN_DIR/$tool" ]]; then
            uv tool install --no-cache --python '>=3.10' "$tool"
        fi
        executable="$UV_TOOL_BIN_DIR/$tool"
    fi
    "$executable" --version
}

node_available() {
    command_exists node && command_exists npm &&
        node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 20 ? 0 : 1)'
}
