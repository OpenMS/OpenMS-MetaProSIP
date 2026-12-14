#!/usr/bin/env bash
# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------
#
# Keeps the issue of one kind of nightly run (jobs 'report-*' of .github/workflows/nightly.yml)
# up to date with the result of that kind's job in this run: a failure opens the issue
# (assigned to $ASSIGNEES) or comments on it, a success closes it. A job that ran out of
# time ends as 'cancelled' and counts as a failure; any other cancelled or skipped run
# changes nothing.
#
# The issue is found by a hidden marker in its body, not by its title, so it may be renamed.
#
# Environment:
#   GH_TOKEN   a token that may read this run's jobs and their check runs and write issues
#   REPO       owner/name; RUN_ID, RUN_URL and EVENT describe this run
#   ASSIGNEES  logins to assign a new issue to, separated by commas (may be empty)
#   KIND       a word for the kind (test, publish): the marker of its issue
#   RESULT     the result of the kind's job (needs.<job>.result)
#   JOB        the name of the kind's job: its jobs in this run are named '<JOB> / ...'
#   TITLE      the title of a new issue
#   WHAT       the first paragraph of a new issue (and of each further failure's comment)
set -euo pipefail

marker="<!-- nightly-report: $KIND -->"

# The open issues of this kind, the oldest first (a duplicate is possible if someone copied
# the marker into another issue; a success closes them all). All pages: the list holds the
# open pull requests too, newest first, so the issue can be beyond the first page.
open_issues() {
  gh api --paginate "repos/$REPO/issues?state=open&per_page=100" |
    jq -r --arg marker "$marker" '.[] | select(.pull_request == null and .user.login == "github-actions[bot]"
                                             and ((.body // "") | contains($marker))) | .number' |
    sort -n
}

# Assigns issue $1 to $ASSIGNEES. That is done after opening the issue, not when opening it:
# a login GitHub cannot assign (a typo, someone who left the organization) would make it
# refuse the whole issue, while this endpoint leaves such logins out.
assign() {
  local args=() login requested=0 assigned
  for login in ${ASSIGNEES//,/ }; do
    args+=(-f "assignees[]=${login#@}")
    requested=$((requested + 1))
  done
  ((requested > 0)) || return 0
  if ! assigned=$(gh api "repos/$REPO/issues/$1/assignees" "${args[@]}" --jq '.assignees | length'); then
    assigned=0
  fi
  if ((assigned < requested)); then
    echo "::warning::Issue #$1 has $assigned of the $requested assignees in NIGHTLY_FAILURE_ASSIGNEES ($ASSIGNEES)"
  fi
}

outcome=$RESULT
failed=""   # a Markdown list of the jobs that failed or ran out of time
if [[ $outcome == failure || $outcome == cancelled ]]; then
  if ! jobs=$(gh api "repos/$REPO/actions/runs/$RUN_ID/jobs?filter=latest&per_page=100" |
                jq -r --arg prefix "$JOB / " '.jobs[] | select(.name | startswith($prefix))
                                              | [.id, (.conclusion // ""), .name, .html_url] | @tsv'); then
    echo "::warning::Could not list the jobs of this run"
    jobs=""
  fi
  timed_out=false
  while IFS=$'\t' read -r id conclusion name url; do
    case $conclusion in
      failure | timed_out)
        failed+="- [$name]($url)"$'\n'
        ;;
      cancelled)
        # a job that reached its time limit ends as 'cancelled', with an annotation that says so
        if ! hit=$(gh api "repos/$REPO/check-runs/$id/annotations?per_page=100" \
                     --jq 'any(.[]; .message | contains("exceeded the maximum execution time"))'); then
          echo "::warning::Could not read the annotations of the cancelled job '$name'"
          hit=false
        fi
        if [[ $hit == true ]]; then
          failed+="- [$name]($url) (ran out of time)"$'\n'
          timed_out=true
        fi
        ;;
    esac
  done <<<"$jobs"
  if [[ $outcome == cancelled && $timed_out == true ]]; then
    outcome=failure
  fi
fi

case $outcome in
  failure)
    body=$(printf '%s\n\nRun: %s (%s)\n\nFailed jobs:\n%s' \
             "$WHAT" "$RUN_URL" "$EVENT" "${failed:-(none found; see the run)}")
    numbers=$(open_issues)
    if [[ -n $numbers ]]; then
      number=$(head -n 1 <<<"$numbers")
      gh api "repos/$REPO/issues/$number/comments" -f body="Failed again. $body" >/dev/null
      echo "Commented on issue #$number"
    else
      body+=$'\n\n'"Opened by \`.github/workflows/nightly.yml\`: a further failure adds a comment, the next successful run closes this issue."$'\n'"$marker"
      number=$(gh api "repos/$REPO/issues" -f title="$TITLE" -f body="$body" --jq .number)
      echo "Opened issue #$number: $TITLE"
      assign "$number"
    fi
    ;;
  success)
    numbers=$(open_issues)
    for number in $numbers; do
      gh api "repos/$REPO/issues/$number/comments" -f body="Fixed: run $RUN_URL ($EVENT) succeeded." >/dev/null
      gh api -X PATCH "repos/$REPO/issues/$number" -f state=closed -f state_reason=completed >/dev/null
      echo "Closed issue #$number"
    done
    ;;
  *)
    echo "Nothing to report: the job '$JOB' ended as '$RESULT'."
    ;;
esac
