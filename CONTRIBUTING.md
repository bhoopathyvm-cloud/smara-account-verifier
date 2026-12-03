# Contributing

Thank you for helping. Questions and problems go to
[Issues](https://github.com/bhoopathyvm-cloud/smara-account-verifier/issues);
security problems go through [SECURITY.md](SECURITY.md).

1. Read [AGENTS.md](AGENTS.md): it applies to everyone, not only to agents.
2. Fork, create a branch named after your OpenSpec change, and run
   `git config core.hooksPath tool/git-hooks`.
3. `dart pub get`, make the change with tests, `dart test`.
4. Open a pull request. Describe what changes for a person who runs the
   tool, and how you tested it.

Changes to the check algorithm must keep every golden vector's verdict, or
come with new vectors from the app's maintainers and a new `formatVersion`.

By contributing you agree that your contribution is licensed under the MIT
licence of this repository. Be respectful and constructive; maintainers may
remove contributions or comments that are not.
