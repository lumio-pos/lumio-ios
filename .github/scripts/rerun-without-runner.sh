#!/usr/bin/env bash
# GitHub cancels a job that no macOS runner takes within 15 minutes. This starts such jobs of a CI run again.
# Usage: .github/scripts/rerun-without-runner.sh <run id> <attempt> <branch>
set -euo pipefail

run=${1:?give the id of the run}
attempt=${2:?give the number of the attempt that ended}
branch=${3:?give the branch of the run}

# A job that no runner took has the runner id 0. One that was cancelled before that has none.
missed=$(gh api "repos/{owner}/{repo}/actions/runs/$run/attempts/$attempt/jobs" --jq '
  [.jobs[] | select(.conclusion != "success" and .conclusion != "skipped")]
  | length > 0 and all(.[]; .runner_id == 0)')
if [[ $missed != true ]]; then
  echo "A job failed on a runner, or none failed. Nothing is started again."
  exit 0
fi

# The runs of a branch share a concurrency group, so an older run can cancel a newer one.
newest=$(gh run list --workflow ci.yml --branch "$branch" --limit 1 --json databaseId --jq '.[0].databaseId')
if [[ $newest != "$run" ]]; then
  echo "Run $newest of $branch is newer. Nothing is started again."
  exit 0
fi

gh run rerun "$run" --failed
echo "Started the jobs without a runner again, after attempt $attempt."
