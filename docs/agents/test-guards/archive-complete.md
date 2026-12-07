# Archive complete

**Where:** `tool/check_archived_changes_complete.sh (CI on pull requests)`

**Catches:** An OpenSpec change archived while tasks are still open, hiding unfinished work.

**What it checks:** A change newly moved to `openspec/changes/archive/` has no `- [ ]` or `- [~]` left in its `tasks.md`.
