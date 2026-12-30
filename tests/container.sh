#!/bin/bash
# Exercise a built image offline, with a read-only checkout and no GPU.
set -euo pipefail
cd "$(dirname "$0")/.."
docker run --rm --network none -v "$PWD:/repo:ro" -w /repo "${1:?Pass the built image tag}" bash -euc '
    bash scripts/verify.sh
    # The project interpreter must see the same packages before and after a rerun.
    packages() {
        python3 -I -c "import importlib.metadata as m; print(sorted((d.metadata.get(\"Name\", \"\"), d.version) for d in m.distributions()))"
    }
    before=$(packages)
    bash install.sh monitoring agents
    [[ "$(packages)" == "$before" ]]
    bash scripts/verify.sh monitoring agents
'
