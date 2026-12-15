# tmpl-ci

Reusable GitHub Actions workflows for the KubeRocketCI template repositories (`tmpl-*`).

Each template calls one workflow from a small `.github/workflows/ci.yml`. The checks live here, so a fix is made once.

## Workflows

| Workflow | Checks |
|---|---|
| `maven.yml` | `mvn verify`, Docker image build, HTTP smoke test |
| `gradle.yml` | `./gradlew build` (Checkstyle, tests, coverage check), Docker image build, HTTP smoke test |
| `native.yml` | `make` or `cmake` build and unit tests for the C and C++ templates, Docker image build, HTTP smoke test |
| `go.yml` | `gofmt`, `go vet`, `go test -race`, binary build, Docker image build, HTTP smoke test |
| `terraform.yml` | `terraform fmt -check`, `init -backend=false`, `validate`, `terraform test` when `tests/*.tftest.hcl` exist |
| `ansible.yml` | `ansible-lint`, syntax check and a run of `tests/test.yml` on localhost |
| `antora.yml` | Antora site build (npm or pnpm), Docker image build, HTTP smoke test |
| `python.yml` | `flake8`, `pylint`, `pytest`, Docker image build, HTTP smoke test |
| `operator.yml` | `make manifests generate` with a clean-diff check, `make vet lint`, `make test` (envtest), Docker image build |
| `docker.yml` | `hadolint`, Docker image build, optional smoke command inside the image |
| `opa.yml` | `opa fmt --fail`, `opa check --strict`, `opa test` |
| `helm.yml` | `helm lint --strict`, `helm template`, and `ct lint` when `ct.yaml` exists |
| `node.yml` | install, lint, type-check, format check, tests with coverage, build, Docker image build, HTTP smoke test (npm or pnpm) |

## Use in a template

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  ci:
    if: github.repository_owner == 'KubeRocketCI'
    uses: KubeRocketCI/tmpl-ci/.github/workflows/maven.yml@v1
    with:
      java-version: "21"
```

The `if` line makes the job skip in a customer's repository that was cloned from the template.

Inputs:

- `maven.yml`: `java-version` (required), `smoke-path` (default `/api/hello`), `port` (default `8080`).
- `gradle.yml`: `java-version` (required), `smoke-path` (default `/api/hello`), `port` (default `8080`).
- `native.yml`: `build-tool` (`make` or `cmake`, required), `lib-dir` (required), `smoke-path` (default `/`), `port` (default `8080`).
- `antora.yml`: `node-version` (required), `package-manager` (default `npm`), `port` (default `8080`).
- `python.yml`: `python-version` (default `3.13`), `smoke-path` (default `/`), `port` (default `8080`).
- `docker.yml`: `smoke-command` (optional shell command run in the image).
- `operator.yml`: no inputs.
- `opa.yml`: `opa-version` (required).
- `helm.yml`: `chart-path` (default `.`).
- `node.yml`: `node-version` (required), `package-manager` (`npm` or `pnpm`, default `npm`), `smoke-path` (default `/`), `port` (default `8080`).
- `go.yml`: `smoke-path` (default `/`), `port` (default `8080`). The Go version comes from `go.mod`.
- `terraform.yml`: `terraform-version` (required), `working-directory` (default `.`).
- `ansible.yml`: `role-name` (default `hello`), `python-version` (default `3.13`).

## Versioning

Templates reference the moving major tag `@v1`. Breaking changes get a new major tag.

## License

Apache License 2.0, see [LICENSE](LICENSE).
