# Issue tracker: GitHub

Issues live in GitHub Issues of this repository. Use the `gh` CLI inside a
clone (it infers the repository).

- Create: `gh issue create --title "..." --body "..."` (heredoc for long bodies).
- Read: `gh issue view <number> --comments`.
- List: `gh issue list --state open --label <label>`.
- Comment: `gh issue comment <number> --body "..."`.
- Labels: `gh issue edit <number> --add-label "..."` / `--remove-label "..."`.
- Close: `gh issue close <number> --comment "..."`.

External pull requests are reviewed as contributions, not as feature
requests.
