#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

base=$(get_base_dir)
config="${XDG_CONFIG_HOME:-$base/.config}"
data="${XDG_DATA_HOME:-$base/.local/share}"
passed=0
failed=0

check() {
    local label=$1 output
    shift
    if output=$("$@" 2>&1); then
        log_success "$label"
        passed=$((passed + 1))
    else
        log_error "$label${output:+ — $output}"
        failed=$((failed + 1))
    fi
}

verify_zsh() {
    local home="${ZDOTDIR:-$base}"
    check Zsh zsh --version
    check "Oh My Zsh" test -d "$home/.oh-my-zsh"
    # shellcheck disable=SC2016
    check "slack function" bash -c 'source "$1" && type slack' _ "$home/.config/shell/slack.sh"
    check "slack env template" test -f "$home/.slack.env"
}

verify_tmux() {
    local plugins="$config/tmux/plugins"
    check Tmux tmux -V
    check TPM test -x "$plugins/tpm/tpm"
    check "tmux-powerkit loads" bash "$plugins/tmux-powerkit/tmux-powerkit.tmux"
}

verify_monitoring() {
    check btop btop --version
    if [[ "$(uname -s)" == Linux ]]; then
        while IFS= read -r tool || [[ -n "$tool" ]]; do
            case "$tool" in ''|'#'*) continue ;; esac
            check "$tool" "$tool" --version
        done < "$CONFIG_DIR/requirements.txt"
    fi
}

verify_node() {
    check "Node.js 20+" node_available
    check npm npm --version
}

verify_nvim() {
    verify_node
    check Neovim nvim --version
    check "Neovim config" test -f "$config/nvim/init.lua"
    check "Snacks image viewer" test -f "$data/nvim/lazy/snacks.nvim/lua/snacks/image/terminal.lua"
    check ImageMagick bash -c 'command -v magick || command -v convert'
    check Ruff ruff --version
    local server
    for server in pyright-langserver bash-language-server lua-language-server \
        vscode-json-language-server yaml-language-server taplo marksman; do
        check "$server" command -v "$server"
    done
}

verify_claude() {
    check "Claude Code" claude --version
    check "Claude statusline" jq -e '.statusLine.command' "$base/.claude/settings.json"
    check "Claude statusline script" test -x "$base/.claude/scripts/statusline.sh"
}

verify_agy() {
    local dir="$base/.gemini/antigravity-cli"
    check "Antigravity CLI" agy --version
    check "agy statusline config" jq -e '.statusLine.command' "$dir/settings.json"
    check "agy statusline renders" python3 -I "$dir/statusline.py" <<< '{}'
}

check_codex_statusline() {
    local file="${CODEX_HOME:-$base/.codex}/config.toml"
    if cmp -s "$CONFIG_DIR/codex/config.toml" "$file"; then return 0; fi
    if python3 -I -c 'import tomllib' 2>/dev/null; then
        python3 -I "$CONFIG_DIR/codex/statusline.py" "$file" check
    else
        uv run --offline --no-project --isolated --with tomlkit==0.13.3 \
            python -I "$CONFIG_DIR/codex/statusline.py" "$file" check
    fi
}

verify_codex() {
    check "Codex CLI" codex --version
    check "Codex statusline" check_codex_statusline
}

if [[ $# -eq 0 ]]; then
    set -- zsh tmux monitoring nvim agents
    if is_docker; then
        check "UTC+9" test "$(date +%z)" = "+0900"
        check htop command -v htop
        check uv uv --version
    fi
    for cmd in python3 curl git rg jq; do check "$cmd" command -v "$cmd"; done
fi

for tool in "$@"; do
    case "$tool" in
        zsh|tmux|monitoring|node|nvim|claude|agy|codex) "verify_$tool" ;;
        uv) check uv uv --version ;;
        agents) verify_claude; verify_agy; verify_codex ;;
        *) log_error "Unknown check: $tool"; exit 2 ;;
    esac
done
log "Results: $passed passed, $failed failed"
if [[ "$failed" -ne 0 ]]; then exit 1; fi
