---
name: git-secret-scrubber
description: Remove leaked secrets from git history using git-filter-repo. Use when credentials, API keys, or passwords were accidentally committed and need to be purged from all commits before force-pushing.
---

# Git Secret Scrubber

## Steps

1. **Identify leaked values**:

   ```bash
   git log --all -p | grep -oE '(PASSWORD|KEY|TOKEN)=[^ "'"'"'<>]+' | sort -u
   ```

2. **Create replacements file** (`/tmp/filter.txt`):

   ```
   leaked-value-1==>REDACTED
   leaked-value-2==>REDACTED
   ```

3. **Scrub history**:

   ```bash
   git filter-repo --replace-text /tmp/filter.txt --force
   ```

4. **Verify clean**:

   ```bash
   git log --all -p | grep -i "leaked-value"
   # Should return nothing
   ```

5. **Force-push**:
   p | grep -i "leaked-value"

   # Should return nothing

   ```

   ```

6. **Force-push**:

   ```bash
   git push --force origin main
   ```

7. **Rotate the secrets** — scrubbing history doesn't un-leak them. Generate new keys/tokens at the provider.

## Prevention

- `.env` in `.gitignore` — never commit
- `env-example.txt` with blank values only
- Pre-commit hook: `git diff --cached | grep -iE 'password|token|key='` to catch leaks before commit
