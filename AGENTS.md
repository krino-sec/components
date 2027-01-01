# AGENTS.md

Public GitHub Actions that run in customers' pipelines. A flaw here is a flaw in theirs.

## Rules

- Pin every action, image and tool by commit SHA, digest or checksum, to a release at least two weeks
  old. Krino's own image, `ghcr.io/krino-sec/dependency-scanner`, is pinned too, but needn't wait.
- No npm package runs in a job that can write to the repository.
- Never wrap `trivy-action` or `setup-trivy`.
- No Krino credentials and no calls to Krino. Package names never leave the customer's CI.
- No input may drop findings, and neither may a file or a variable in the customer's job.
- Trivy never has the network and a customer's image at once, and never a registry's credentials.
- Test data is synthetic, with `CVE-2099-*` identifiers and invented names.

## Conventions

- British English. Wrap at 100 characters.
- Conventional Commits. Each commit lands on `main` as written and decides the release.
- No squashing. Rebase onto `main` and keep the history linear.
