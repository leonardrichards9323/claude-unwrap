#!/usr/bin/env bash
# Deterministic repo checks. Exit non-zero on any failure.
set -u
fail=0
emdash=$(printf '\xe2\x80\x94')
hits=$(git ls-files '*.md' '*.txt' '*.yml' '*.sh' | grep -v -e '^mods/vendor/' -e '^skills/vendor/' | xargs grep -l "$emdash" 2>/dev/null)
if [ -n "$hits" ]; then echo "Em dash found in:"; echo "$hits"; fail=1; fi
for f in $(git ls-files '*SKILL.md' | grep -v -e '^mods/vendor/' -e '^skills/vendor/'); do
  head -5 "$f" | grep -q '^name:' || { echo "Missing name frontmatter: $f"; fail=1; }
  head -5 "$f" | grep -q '^description:' || { echo "Missing description frontmatter: $f"; fail=1; }
done
# Raw outside text never goes into Git (standards/SECURITY.md section 2).
raw=$(git ls-files -- 'signals/' 'corrections/*.jsonl' 'corrections/*.jsonl.*')
if [ -n "$raw" ]; then echo "Signals and correction queues must not be tracked:"; echo "$raw"; fail=1; fi
# Text that agents write and other agents read: printable ASCII only. Read from the
# index, so a checkout's CRLF line endings do not count.
for f in $(git ls-files 'standards/CHECKS.md'); do
  if [ "$(git cat-file blob ":$f" | LC_ALL=C tr -d '\n\040-\176' | wc -c)" -ne 0 ]; then
    echo "Bytes other than printable ASCII in $f"; fail=1
  fi
done
# Learned rules (standards/rules.d/*.rule) are data: scripts/run-rules.sh validates
# them and applies each with grep -E. Nothing in them is ever run.
if [ -f scripts/run-rules.sh ]; then bash scripts/run-rules.sh || fail=1; fi
[ $fail -eq 0 ] && echo "All checks passed"
exit $fail
