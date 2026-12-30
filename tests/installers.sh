#!/bin/bash
# Offline smoke tests. All installer writes go to a disposable home.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" LOG_FILE="$tmp/setup.log" SHELL=/bin/bash
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
export PATH="$tmp/bin:$PATH" DOCKER_BUILD=false
unset ZDOTDIR CODEX_HOME
mkdir -p "$tmp/bin" "$HOME/.local/bin" "$HOME/.claude"
printf '# existing comment' > "$HOME/.bashrc"
printf '{"keep":true}\n' > "$HOME/.claude/settings.json"
for cmd in btop claude agy codex; do
    printf '#!/bin/bash\nexit 0\n' > "$tmp/bin/$cmd"
done
for cmd in curl pip pip3; do
    # shellcheck disable=SC2016
    printf '#!/bin/bash\necho unexpected >> "$HOME/errors"\nexit 1\n' > "$tmp/bin/$cmd"
done
cat > "$tmp/bin/uname" <<'SH'
#!/bin/bash
echo "${TEST_OS:-Linux}"
SH
cat > "$tmp/bin/uv" <<'SH'
#!/bin/bash
set -eu
[[ "$1 $2" == "tool install" && "${!#}" == nvitop ]]
[[ "$UV_TOOL_BIN_DIR" == "$HOME/.local/bin" ]]
mkdir -p "$UV_TOOL_BIN_DIR"
printf '#!/bin/bash\nexit 0\n' > "$UV_TOOL_BIN_DIR/nvitop"
chmod +x "$UV_TOOL_BIN_DIR/nvitop"
echo nvitop >> "$HOME/installed"
SH
chmod +x "$tmp/bin/"*
# Simulate an existing project copy. It must not substitute for a user tool.
export VIRTUAL_ENV="$tmp/project"
mkdir -p "$VIRTUAL_ENV/bin"
cp "$tmp/bin/pip" "$VIRTUAL_ENV/bin/nvitop"
export PATH="$VIRTUAL_ENV/bin:$PATH"

if bash install.sh monitoring unknown >/dev/null 2>&1; then exit 1; fi
[[ ! -e "$HOME/installed" ]]
TEST_OS=Darwin bash install.sh monitoring
[[ ! -e "$HOME/installed" ]]
bash install.sh monitoring agents
cmp config/codex/config.toml "$HOME/.codex/config.toml"
bash scripts/install_python.sh
bash install.sh agents
[[ "$(cat "$HOME/installed")" == nvitop ]]
[[ "$(grep -c '^export PATH=' "$HOME/.bashrc")" == 1 ]]
[[ ! -e "$HOME/errors" ]]
jq -e '.keep and .statusLine.command' "$HOME/.claude/settings.json" >/dev/null
PATH="$HOME/.local/bin:$PATH" bash scripts/verify.sh monitoring agents

printf 'invalid' > "$HOME/.claude/settings.json"
if bash install.sh agents >/dev/null 2>&1; then exit 1; fi
[[ "$(cat "$HOME/.claude/settings.json")" == invalid ]]
cp "$tmp/bin/pip" "$tmp/bin/agy"
if bash install.sh agy >/dev/null 2>&1; then exit 1; fi
if bash scripts/verify.sh agy >/dev/null 2>&1; then exit 1; fi
echo "Installer smoke tests passed."
