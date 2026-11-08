#!/usr/bin/env bash
# The installer is Bash-only; its isolated Git/filesystem tests use Python 3.12.
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "${PYTHON:-python3.12}" "$KIT/tests/test_assemble.py" "$BASH"
