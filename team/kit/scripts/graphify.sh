#!/usr/bin/env bash
# The only way to run graphify in a repo (standards/CODE-GRAPH.md): the pinned version,
# installed from a hash-locked file, offline, with an allowlist of read-only subcommands.
#   bash scripts/graphify.sh query "<question>"   (also explain, path, affected, section,
#   god-nodes, cycles, update, --version)
#   bash scripts/graphify.sh --install            (used by graphify-session.sh)
set -u
GRAPHIFY_VERSION="0.9.127"   # pinned; upgrade only after a review (standards/CODE-GRAPH.md)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
req="$here/graphify-requirements.txt"
base="${GRAPHIFY_HOME:-$HOME/.cache/graphify}"
[ -n "$base" ] || exit 1
venv="$base/$GRAPHIFY_VERSION"
py=""; bin=""
for c in "$venv/bin/python" "$venv/Scripts/python.exe"; do [ -x "$c" ] && { py=$c; break; }; done
for c in "$venv/bin/graphify" "$venv/Scripts/graphify.exe"; do [ -x "$c" ] && { bin=$c; break; }; done
ready() { [ -n "$bin" ] && [ -f "$venv/.installed" ]; }

if [ "${1:-}" = "--install" ]; then
  ready && exit 0
  [ -f "$req" ] || { echo "missing $req"; exit 1; }
  mkdir -p "$base" || exit 1
  # One install at a time across all repos on this machine (the install is shared).
  ilock="$base/.install-$GRAPHIFY_VERSION.lock"
  if ! mkdir "$ilock" 2>/dev/null; then
    if [ -n "$(find "$ilock" -maxdepth 0 -mmin +15 2>/dev/null)" ]; then
      rmdir "$ilock" 2>/dev/null; mkdir "$ilock" 2>/dev/null || exit 1
    else
      for _ in $(seq 1 90); do sleep 2; [ -f "$venv/.installed" ] && exit 0; [ -d "$ilock" ] || break; done
      [ -f "$venv/.installed" ] && exit 0; exit 1
    fi
  fi
  trap 'rmdir "$ilock" 2>/dev/null' EXIT
  [ -f "$venv/.installed" ] && exit 0
  rm -rf "${venv:?}"
  # Wheels only (no sdist builds, which would fetch unhashed build tools), hashes required,
  # and no repo or user uv/pip config can change where packages come from.
  if command -v uv >/dev/null 2>&1; then
    uv venv -q --no-config --python ">=3.11.5,<3.15" "$venv" \
      && uv pip install -q --no-config --python "$venv" --require-hashes --no-build -r "$req" || { rm -rf "${venv:?}"; exit 1; }
  elif command -v python3 >/dev/null 2>&1 && python3 -c 'import sys; sys.exit(not ((3,11,5) <= sys.version_info[:3] < (3,15)))'; then
    python3 -m venv "$venv" || { rm -rf "${venv:?}"; exit 1; }
    for c in "$venv/bin/python" "$venv/Scripts/python.exe"; do [ -x "$c" ] && py=$c; done
    PIP_CONFIG_FILE=/dev/null "$py" -m pip install -q --isolated --require-hashes --only-binary :all: -r "$req" || { rm -rf "${venv:?}"; exit 1; }
  else
    echo "graphify needs uv, or Python 3.11.5-3.14, to install"; exit 1
  fi
  : > "$venv/.installed"; exit 0
fi

case "${1:-}" in
  query|explain|path|affected|section|god-nodes|cycles|update|--version|--help) ;;
  *) echo "scripts/graphify.sh: '${1:-}' is not allowed. Allowed: query, explain, path, affected, section, god-nodes, cycles, update (standards/CODE-GRAPH.md)" >&2; exit 2 ;;
esac
# Arguments are bounded too: update only the repo itself, and no flag that picks a model
# backend, a model, an API or an output path.
if [ "${1:-}" = update ] && { [ "$#" -ne 2 ] || [ "$2" != . ]; }; then
  echo "scripts/graphify.sh: only 'update .' is allowed" >&2; exit 2
fi
for a in "$@"; do
  case "$a" in --backend*|--model*|--api*|--out*|--output*|--export*|--postgres*|--global*|--google*)
    echo "scripts/graphify.sh: '$a' is not allowed (offline only)" >&2; exit 2 ;; esac
done
ready || { echo "graphify is not installed yet: session start installs it in the background (see graphify-out/session-build.log). Work without the graph for now." >&2; exit 1; }
export GRAPHIFY_BACKEND=none GRAPHIFY_QUERY_LOG_DISABLE=1 PYTHONHASHSEED=0
exec "$bin" "$@"
