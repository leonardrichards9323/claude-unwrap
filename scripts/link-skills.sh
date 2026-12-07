#!/usr/bin/env bash
# Put the adapted skills (and the vendored grill-with-ui) into Claude Code's user skill folder.
# Kept for old instructions: the work is step 1 of scripts/setup-install.sh (decision record 0022).
exec bash "$(cd "$(dirname "$0")" && pwd)/setup-install.sh" --links-only "$@"
