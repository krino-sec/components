# Krino GitHub Actions

GitHub Actions for [Krino](https://krinosec.com). There are none to use yet. They are being built.

The GitLab CI/CD components are at <https://gitlab.com/krino-sec/components>.

## Development

Install the tools and the Git hooks once in each clone.

```sh
npm ci --ignore-scripts
npx prek install
```

The hooks run quick static checks, and commitlint checks each commit message. CI runs commitlint
again on every commit in a pull request.

## Releases

Every merge to `main` is released from its Conventional Commit. `fix` and `perf` give a patch
release, `feat` a minor one, and a breaking change a major one. Other types release nothing.

Releases are immutable. Pin an action by its full commit SHA.

## Licence

[Apache 2.0](LICENSE).
