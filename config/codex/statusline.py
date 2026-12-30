"""Read or update only tui.status_line in an existing Codex config."""
import os
from pathlib import Path
import sys
from tempfile import NamedTemporaryFile

try:
    import tomllib as toml
except ImportError:
    import tomlkit as toml


def main():
    target = Path(sys.argv[1]).resolve()
    template = Path(__file__).with_name("config.toml")
    desired = toml.loads(template.read_text(encoding="utf-8"))["tui"]["status_line"]
    current = target.read_bytes().decode()
    if toml.loads(current).get("tui", {}).get("status_line") == desired:
        return
    if sys.argv[2] != "apply":
        sys.exit("Unexpected Codex tui.status_line")

    import tomlkit

    doc = tomlkit.parse(current)
    if "tui" not in doc:
        doc["tui"] = tomlkit.table()
    doc["tui"]["status_line"] = desired
    updated = tomlkit.dumps(doc)
    if toml.loads(updated)["tui"]["status_line"] != desired:
        sys.exit("Invalid Codex status line")
    # Replace atomically with private permissions, even for a symlinked config.
    with NamedTemporaryFile(dir=target.parent, delete=False) as tmp:
        tmp.write(updated.encode())
    os.replace(tmp.name, target)


if __name__ == "__main__":
    main()
