# AGENTS.md

Keep installers idempotent and usable both on the host and during unattended Docker builds.

- Source `scripts/utils.sh` first. Use `get_base_dir` for user files (`/workspace` in Docker, `$HOME` on the host), `$CONFIG_DIR` for repo configs, and `run_privileged` for system changes.
- Use `add_block_to_shell_configs` for shared shell setup. Keep code sourced by both Bash and Zsh compatible with both.
- Keep system packages in `config/apt-packages.txt` and Linux monitoring CLI names in `config/requirements.txt`. Use isolated `uv tool` environments. Preserve the base Python environment and project dependencies.
- In `dockerfile`, preserve the Kakao APT mirror and copy each tool’s config and installer just before its install step to keep earlier layers cached.
- Keep Slack credentials in `~/.slack.env`. Never commit them or include them in images.

Run offline installer tests with `bash tests/installers.sh`. Build with `bash build.sh <base_image>`. Run `bash scripts/verify.sh` in the installed environment and `bash tests/container.sh <image_tag>` for offline image checks.

Keep [English](README.md) and [Korean](README.ko.md) quick starts in sync when setup or usage changes. Document installer conventions here.

## Local checks

Keep pre-commit local to this checkout. With uv and ShellCheck on PATH, run these commands from the repository root.

```bash
uv venv .git/pre-commit-venv
uv pip install --python .git/pre-commit-venv/bin/python pre-commit
.git/pre-commit-venv/bin/pre-commit install
.git/pre-commit-venv/bin/pre-commit run --all-files
```

## Commit messages

Use a Conventional Commits title (`type(scope): short imperative description`). Prefer the title alone.
Add a brief summary when the title leaves the purpose or design unclear. Use bullets for distinct key changes.
For broad changes that need both, put the summary before the bullets.
Separate sections with a blank line. Start each bullet with `- ` at the beginning of the line.
