#!/usr/bin/env bash
# Apply merge settings and the main-branch ruleset to the KubeRocketCI tmpl-* repositories.
# Re-runnable. Usage: scripts/protect-templates.sh [--dry-run] [repo ...]
# Requires: gh (repo admin rights), jq.
set -euo pipefail

ORG=KubeRocketCI
RULESET_NAME="main protection"
DRY=0
REPOS=()
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    *) REPOS+=("${a#"$ORG"/}") ;;
  esac
done

if [ ${#REPOS[@]} -eq 0 ]; then
  mapfile -t REPOS < <(gh repo list "$ORG" --limit 200 --json name --jq '.[].name | select(startswith("tmpl-"))' | tr -d '\r')
fi

run() {
  if [ "$DRY" = 1 ]; then echo "  DRY: $*"; else "$@" > /dev/null; fi
}

for repo in "${REPOS[@]}"; do
  echo "== $ORG/$repo"
  branch=$(gh api "repos/$ORG/$repo" --jq .default_branch | tr -d '\r')
  sha=$(gh api "repos/$ORG/$repo/commits/$branch" --jq .sha | tr -d '\r')

  # Required checks = successful GitHub Actions check runs on the head of the default branch
  # (Dependabot and other apps also report check runs, those must not become required).
  checks=$(gh api "repos/$ORG/$repo/commits/$sha/check-runs?per_page=100" \
    --jq '[.check_runs[] | select(.conclusion=="success" and .app.slug=="github-actions" and .name!="Dependabot") | .name] | unique' | tr -d '\r')
  if [ "$checks" = "[]" ]; then
    echo "  WARN: no successful check on $branch, ruleset gets no required status check"
  else
    echo "  required checks: $checks"
  fi

  run gh api -X PATCH "repos/$ORG/$repo" \
    -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
    -F allow_auto_merge=true -F delete_branch_on_merge=true \
    -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY

  # Fails while the organization forbids it. Dependabot auto-approve then needs an org owner to
  # enable "Allow GitHub Actions to create and approve pull requests" in the org Actions settings.
  run gh api -X PUT "repos/$ORG/$repo/actions/permissions/workflow" \
    -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true \
    || echo "  WARN: could not allow GitHub Actions to approve pull requests (organization setting)"

  body=$(jq -n --arg name "$RULESET_NAME" --argjson checks "$checks" '
    {
      name: $name, target: "branch", enforcement: "active",
      conditions: { ref_name: { include: ["~DEFAULT_BRANCH"], exclude: [] } },
      bypass_actors: [ { actor_id: 5, actor_type: "RepositoryRole", bypass_mode: "pull_request" } ],
      rules: (
        [ { type: "deletion" }, { type: "non_fast_forward" },
          { type: "pull_request", parameters: {
              required_approving_review_count: 1,
              dismiss_stale_reviews_on_push: false,
              require_code_owner_review: false,
              require_last_push_approval: false,
              required_review_thread_resolution: false } } ]
        + ( if ($checks | length) > 0 then
            [ { type: "required_status_checks", parameters: {
                strict_required_status_checks_policy: false,
                required_status_checks: [ $checks[] | { context: . } ] } } ]
          else [] end )
      )
    }')

  id=$(gh api "repos/$ORG/$repo/rulesets" --jq ".[] | select(.name==\"$RULESET_NAME\") | .id" | tr -d '\r')
  if [ -n "$id" ]; then
    echo "  updating ruleset $id"
    if [ "$DRY" = 1 ]; then echo "  DRY: PUT ruleset"; else echo "$body" | gh api -X PUT "repos/$ORG/$repo/rulesets/$id" --input - > /dev/null; fi
  else
    echo "  creating ruleset"
    if [ "$DRY" = 1 ]; then echo "  DRY: POST ruleset"; else echo "$body" | gh api -X POST "repos/$ORG/$repo/rulesets" --input - > /dev/null; fi
  fi
done
