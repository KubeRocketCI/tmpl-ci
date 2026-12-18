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
| `helm.yml` | `helm dependency build`, `helm lint --strict`, `helm template`, and `ct lint` when `ct.yaml` exists |
| `dependabot-automerge.yml` | For Dependabot PRs only: approve and enable squash auto-merge for patch and minor updates |
| `commit-validate.yml` | Pull request title must look like `fix: Capitalized message` (types `fix`, `feat`, `docs`, `style`, `refactor`, `test`, `chore`, `ci`, `build`, `perf`, `revert`); skipped for Dependabot |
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
- `dependabot-automerge.yml`: no inputs. The caller needs `contents: write` and `pull-requests: write`.
- `node.yml`: `node-version` (required), `package-manager` (`npm` or `pnpm`, default `npm`), `smoke-path` (default `/`), `port` (default `8080`).
- `go.yml`: `smoke-path` (default `/`), `port` (default `8080`). The Go version comes from `go.mod`.
- `terraform.yml`: `terraform-version` (required), `working-directory` (default `.`).
- `ansible.yml`: `role-name` (default `hello`), `python-version` (default `3.13`).

## Dependabot auto-merge

Each template has a weekly, grouped `.github/dependabot.yml` and a `dependabot-automerge.yml` workflow that calls the reusable workflow:

```yaml
name: Dependabot auto-merge
on: pull_request
jobs:
  automerge:
    if: github.actor == 'dependabot[bot]' && github.repository_owner == 'KubeRocketCI'
    permissions:
      contents: write
      pull-requests: write
    uses: KubeRocketCI/tmpl-ci/.github/workflows/dependabot-automerge.yml@v1
```

Patch and minor updates are approved and auto-merged once the required check passes. Major updates and GitHub Actions updates are left for manual review.

## Commit validate

Templates are squash-merged with the pull request title as the commit title, so the check validates the title. A template calls it like this:

```yaml
name: commit-validate
on:
  pull_request:
    types: [opened, edited, synchronize, reopened]
jobs:
  commit-validate:
    uses: KubeRocketCI/tmpl-ci/.github/workflows/commit-validate.yml@v1
```

The optional `pattern` input replaces the default regular expression. The check does not run on `main`, so `protect-templates.sh` does not make it a required check.

## Branch protection

`scripts/protect-templates.sh [--dry-run] [repo ...]` applies the settings to all `tmpl-*` repositories (or the repositories given). It needs `gh` with repository admin rights and `jq`, and it can be run again at any time.

- Merge settings: squash only, auto-merge on, merged branches deleted, GitHub Actions may approve pull requests.
- Ruleset `main protection`: pull request with 1 approval, no force push, no deletion. The required status checks are the successful check runs on the head of `main`. Repository admins can bypass through a pull request.

## Versioning

Templates reference the moving major tag `@v1`. Breaking changes get a new major tag.

## License

Apache License 2.0, see [LICENSE](LICENSE).
