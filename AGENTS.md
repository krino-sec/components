# AGENTS.md

Public GitHub Actions that run in customers' pipelines. A flaw here is a flaw in theirs.

## Rules

- Pin every action, image and tool by commit SHA, digest or checksum, to a release at least two weeks
  old.
- Never wrap `trivy-action` or `setup-trivy`.
- No Krino credentials and no calls to Krino. Package names never leave the customer's CI.
- No input may drop findings.
- Test data is synthetic, with `CVE-2099-*` identifiers and invented names.

## Conventions

- British English. Wrap at 100 characters.
- Conventional Commits. The pull request title becomes the commit on `main` and decides the release.
