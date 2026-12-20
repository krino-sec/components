# Krino GitHub Actions

GitHub Actions for [Krino](https://krinosec.com).

The GitLab CI/CD components are at <https://gitlab.com/krino-sec/components>.

## Dependency scanning

Writes a CycloneDX SBOM for each lockfile in a repository, and keeps them as a workflow artefact.
Krino can't read them from GitHub yet. That is being built.

```yaml
name: Dependency scanning

on:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  dependencies:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@<commit SHA>
        with:
          persist-credentials: false
      - uses: krino-sec/components/dependency-scanning@<commit SHA>
```

- **It needs a Linux runner with Docker,** such as GitHub's own, and a job without `container:`.
- **Nothing leaves the workflow.** It runs a
  [container image](https://github.com/krino-sec/dependency-scanner) with no network, on a read-only
  mount of the repository. That page lists the lockfiles it reads.
- **It scans the whole workspace,** so check out all of it. Maven and Gradle projects need a file
  generated first, in the same job.
- **A lockfile that can't be read fails the job,** and no SBOMs are kept. Requirements with no exact
  version, and projects with no lockfile, give a warning.

The artefact is named `krino-dependency-sboms`. If a workflow runs the action more than once, give
each a `suffix`. With `suffix: api`, the name is `krino-dependency-sboms-api`.

## Development

Install the tools and the Git hooks once in each clone.

```sh
npm ci --ignore-scripts
npx prek install
```

The hooks run quick static checks, and commitlint checks each commit message. CI runs commitlint
again on every commit in a pull request.

## Releases

Every merge to `main` is released from its Conventional Commits. `fix` and `perf` give a patch
release, and `feat` a minor one. Other types release nothing.

Releases stay on 0.x until the actions are stable. Until then a breaking change is a minor release
too, so read the notes before upgrading.

Releases are immutable. Pin an action by its full commit SHA.

## Licence

[Apache 2.0](LICENSE).
