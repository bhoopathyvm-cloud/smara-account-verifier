# Secrets scan

**Where:** `tool/check_secrets.sh (pre-commit hook and CI)`

**Catches:** A key, token, `.env` file, private path or personal e-mail address published in this public repository.

**What it checks:** Staged changes (hook) and every tracked file (CI) contain no private-key block, common token, `.env`/key file, home-directory path or e-mail address other than GitHub noreply.
