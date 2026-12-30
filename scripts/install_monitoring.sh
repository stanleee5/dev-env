#!/bin/bash
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/utils.sh"

# Ubuntu releases without an APT candidate can use the static upstream build.
install_btop_binary() (
    local arch digest tmp
    arch=$(uname -m)
    case "$arch" in
        x86_64) digest=af589cf82cc9ea9c29ce050b9239a13bef2d1492256d476156e1054a42ce89ad ;;
        aarch64) digest=95328e26ab08f42033af26628e2d169206a5a420f35669ce17459ef85114c14c ;;
        *) log_error "Install btop manually on $arch"; exit 1 ;;
    esac
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "https://github.com/aristocratos/btop/releases/download/v1.4.8/btop-$arch-unknown-linux-musl.tar.gz" -o "$tmp/btop.tar.gz"
    printf '%s  %s\n' "$digest" "$tmp/btop.tar.gz" | sha256sum -c -
    tar -xzf "$tmp/btop.tar.gz" -C "$tmp" ./btop/bin/btop
    install -Dm755 "$tmp/btop/bin/btop" "$UV_TOOL_BIN_DIR/btop"
)

setup_tool_paths
if ! command_exists btop; then
    case "$(uname -s)" in
        Darwin) brew install btop ;;
        Linux) install_btop_binary ;;
        *) log_error "Install btop manually on this platform"; exit 1 ;;
    esac
fi
btop --version

# macOS has no NVIDIA driver. Docker builds must work without GPU access.
if [[ "$(uname -s)" == Linux ]]; then
    while IFS= read -r tool || [[ -n "$tool" ]]; do
        case "$tool" in ''|'#'*) continue ;; esac
        install_uv_tool "$tool"
    done < "$CONFIG_DIR/requirements.txt"
fi
