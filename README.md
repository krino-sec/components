# Krino GitHub Actions

GitHub Actions for [Krino](https://krinosec.com).

The GitLab CI/CD components are at <https://gitlab.com/krino-sec/components>.

## Container scanning

Scans an image with [Trivy](https://trivy.dev), and keeps its JSON report and a CycloneDX SBOM as a
workflow artefact, for Krino to read. Run it after the image is pushed.

```yaml
name: Build

on:
  push:
    branches: [main]
    tags: ["v*"]

permissions:
  contents: read
  packages: write

jobs:
  build:
    runs-on: ubuntu-24.04
    env:
      IMAGE: ghcr.io/example-org/api:${{ github.sha }}
    steps:
      # Check out, sign in, build and push the image, then:
      - uses: krino-sec/components/container-scanning@<commit SHA>
        with:
          image: ${{ env.IMAGE }}
```

- **It needs a Linux runner with Docker,** such as GitHub's own, and a job without `container:`.
- **It keeps every finding.** No input, variable or `.trivyignore` can drop one, and findings never
  fail the job. A later step can fail the build on some of them, by reading the file in the `report`
  output. Krino reads only runs that succeed, though, so it won't see that scan.
- **Your image stays on the runner.** Docker pulls it, so private registries work once the job has
  signed in. Trivy never sees those credentials, and has no network while it reads the image.
- **An image in the runner's Docker is scanned from there.** Otherwise it is pulled. Krino can only
  use the scan of an image that hasn't been pushed once it is, while its tag still points at it.
- **It scans one platform** of a multi-platform image, which is the runner's own.
- **Trivy is pinned by digest,** and CI checks Aqua's signature on it. It downloads its database from
  `mirror.gcr.io`. To use a copy of your own, set `db-repository`, and `java-db-repository` for images
  with Java archives. Both must allow pulls without signing in.

The artefact is named `krino-scan`. If a workflow scans more than one image, run the action once for
each and give each a `suffix`. With `suffix: worker`, the name is `krino-scan-worker`.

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
