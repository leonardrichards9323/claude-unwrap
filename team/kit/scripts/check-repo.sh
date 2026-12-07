#!/usr/bin/env bash
# Deterministic repo checks (a gate). Exit non-zero on any failure.
# Synced from the Home Repo team/kit. Do not edit here.
set -u
fail=0

# 1. No data files or env files in Git (standards/SECURITY.md sections 1 and 3).
bad=$(git ls-files | grep -Ei '(^|/)(data|out)/|(^|/)\.env$|\.(csv|tsv|xlsx|xls|jsonl|ndjson|parquet|sqlite|sqlite3|db|dump|bak)$' | grep -v '^tests/fixtures/' || true)
if [ -n "$bad" ]; then echo "Data or env files must not be tracked:"; echo "$bad"; fail=1; fi

# 2. No em dashes in text files.
emdash=$(printf '\xe2\x80\x94')
hits=$(git ls-files '*.md' '*.txt' '*.yml' '*.yaml' '*.sh' '*.py' '*.toml' '*.html' | grep -v '^\.claude/skills/' | xargs -r grep -l "$emdash" 2>/dev/null || true)
if [ -n "$hits" ]; then echo "Em dash found in:"; echo "$hits"; fail=1; fi

# 3. No skipped or disabled tests without a linked issue.
skips=$(git ls-files 'tests/*.py' 'tests/**/*.py' | xargs -r grep -nE '@pytest\.mark\.(skip|xfail)|pytest\.skip\(' 2>/dev/null | grep -v '#[0-9]\+' || true)
if [ -n "$skips" ]; then echo "Skipped tests need an issue number (#123) on the same line:"; echo "$skips"; fail=1; fi

# 4. Raw outside text never goes into Git: signals and the corrections queue.
raw=$(git ls-files -- 'signals/' 'corrections/*.jsonl' 'corrections/*.jsonl.*')
if [ -n "$raw" ]; then echo "Signals and correction queues must not be tracked:"; echo "$raw"; fail=1; fi

# 4b. The code graph is never tracked (standards/CODE-GRAPH.md): a tracked file or link
# under graphify-out/ could make the session hooks write outside the repo.
graph=$(git ls-files -- 'graphify-out/' 'graphify-out')
if [ -n "$graph" ]; then echo "graphify-out/ must not be tracked:"; echo "$graph"; fail=1; fi

# 5. Learned rules: standards/rules.d/*.rule, per repo and never synced. They are data:
# scripts/run-rules.sh validates them and applies each with grep -E. Nothing in them runs.
bash scripts/run-rules.sh || fail=1

[ $fail -eq 0 ] && echo "Repo checks passed"
exit $fail
