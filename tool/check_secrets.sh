#!/bin/sh
# Fails when changes would publish a secret or private material. This
# repository is public, so it runs before every commit (pre-commit hook) and
# in CI over the whole tree.
#
#   tool/check_secrets.sh --staged   the staged changes (pre-commit)
#   tool/check_secrets.sh --tree     every tracked file (CI)
#
# It looks for: private-key blocks, common token formats, .env files and key
# folders, absolute home-directory paths, and e-mail addresses other than
# GitHub's noreply form. A real finding is fixed, never allow-listed; a false
# positive is allowed only by adding the exact file to the list below with a
# reason in the same commit.

set -eu

mode="${1:---staged}"

# Files allowed to contain matches (path, then a reason). Keep it short.
allow='
tool/check_secrets.sh
'

case "$mode" in
  --staged) files=$(git diff --cached --name-only --diff-filter=ACMR) ;;
  --tree) files=$(git ls-files) ;;
  *) echo "usage: $0 [--staged|--tree]" >&2; exit 2 ;;
esac

status=0
for f in $files; do
  case "$f" in
    .env|.env.*|*/.env|*/.env.*|Keys/*|*/Keys/*|*.pem|*.p12|*.p8|*.keystore|*.jks|*.mobileprovision)
      echo "check_secrets: $f must never be committed" >&2
      status=1
      continue ;;
  esac
  printf '%s\n' "$allow" | grep -qxF "$f" && continue
  [ -f "$f" ] || continue
  # Binary files (the ZIP vectors) are checked as text too; matches are rare.
  # The public security contact (SECURITY.md) is the one allowed address.
  hits=$(LC_ALL=C sed 's/security@smaraaccount\.com//g' "$f" 2>/dev/null | LC_ALL=C grep -nE \
    -e '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
    -e '(ghp|gho|ghs|ghu|github_pat)_[A-Za-z0-9_]{20,}' \
    -e 'AKIA[0-9A-Z]{16}' \
    -e 'xox[abpors]-[A-Za-z0-9-]{10,}' \
    -e 'sk-[A-Za-z0-9]{32,}' \
    -e '/(Users|home)/[A-Za-z0-9._-]+/' \
    -e '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' \
    2>/dev/null | LC_ALL=C grep -vE 'users\.noreply\.github\.com|noreply@anthropic\.com' || true)
  if [ -n "$hits" ]; then
    echo "check_secrets: $f:" >&2
    printf '%s\n' "$hits" | cut -c1-160 | sed 's/^/    /' >&2
    status=1
  fi
done

if [ "$status" -ne 0 ]; then
  echo "check_secrets: remove the material above (this repository is public)." >&2
fi
exit "$status"
