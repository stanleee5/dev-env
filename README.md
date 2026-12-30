# dev-env

**English** | [한국어](README.ko.md)

Set up Zsh, tmux, Neovim, monitoring and coding agents on a host or an Ubuntu-based ML image. The installers leave your Python packages and pip settings alone.

## Host

For a full setup, have Bash 5+, Zsh, tmux, Git, curl, jq, ripgrep, Python 3, a C compiler and ImageMagick available. On macOS, Homebrew supplies missing monitoring and language tools.

```bash
bash install.sh                    # Full setup
bash install.sh monitoring         # Monitoring only
bash install.sh zsh tmux nvim      # Or choose modules
bash install.sh agents             # Or choose claude, agy or codex
```

- **Monitoring** — btop on macOS and Linux, plus nvitop on Linux for NVIDIA GPUs. Docker also includes htop.
- **Neovim** — Reuses Node.js 20+ with npm or installs Node.js 24. Open `nvim image.png` in Ghostty or Herdr.
- **Python** — Missing nvitop and Ruff (for Neovim) get separate `uv tool` environments. Manage notebooks and project dependencies in each project.
- **Codex** — [Status line](config/codex/config.toml) shows the model, reasoning level, remaining context, directory, branch and usage limits. Custom configs are merged using an isolated TOML editor.

## Docker

Build from the repository root. Omit `--gpus all` on CPU-only hosts. Add `-e HC_TERMINAL_ID` for Herdr.

```bash
bash build.sh lmsysorg/sglang:v0.5.9
docker run -it --gpus all -v "$PWD:/repo" -w /repo dice/sglang:v0.5.9 zsh
```

Set `IMAGE_PREFIX` to change the `dice` prefix. Mount the repo at `/repo` to keep the image's settings visible. Reusing a volume at `/workspace` retains old settings across rebuilds.

Behind a TLS proxy, set `DEV_ENV_CA_BUNDLE` to the path of a complete trusted PEM bundle. BuildKit mounts it only during installation.

## Verify

Start a new shell and run `bash scripts/verify.sh` from the repo root, or check selected modules with `bash scripts/verify.sh monitoring agents`. Sign in to each agent separately.

[Settings](config/) · [Installers](scripts/) · [Contributing](AGENTS.md)
