#!/bin/sh
# check calls each test function by name, which shellcheck cannot follow;
# older shellcheck releases name the finding SC2317, newer ones SC2329.
# shellcheck disable=SC2317,SC2329
# Tests templates/compliance-results.sh. Each refusal has a twin that passes,
# which differs from it only in what the refusal is about. Each test prints
# "ok" or "FAIL" with its name, and the script exits 1 when any test fails.
set -u
cd "$(dirname "$0")/.." || exit 2
script=templates/compliance-results.sh
out=$(mktemp)
err=$(mktemp)
trap 'rm -f "$out" "$err"' EXIT
failed=0
status=0

run() {
  sh "$script" "$@" >"$out" 2>"$err"
  status=$?
}

exits() { [ "$status" -eq "$1" ]; }
says() { grep -q -- "$1" "$err"; }
quiet() { [ ! -s "$err" ]; }
silent() { [ ! -s "$out" ]; }
has() { grep -q -- "$1" "$out"; }

check() {
  if "$2"; then
    echo "ok   $1"
  else
    echo "FAIL $1"
    echo "  exit $status; stdout:"
    sed 's/^/    /' "$out"
    echo "  stderr:"
    sed 's/^/    /' "$err"
    failed=1
  fi
}

every_job_passes() {
  run lint=success test=success audit=success secrets=success
  exits 0 && quiet && [ "$(cat "$out")" = '{
  "schema": "trew/results/v1",
  "rules": [
    {"id": "ruby-standards/BASE-3", "result": "pass"},
    {"id": "ruby-standards/BASE-4", "result": "pass"},
    {"id": "ruby-standards/BASE-5", "result": "pass"},
    {"id": "ruby-standards/BASE-6", "result": "pass"},
    {"id": "gates/lint", "result": "pass"},
    {"id": "gates/test", "result": "pass"},
    {"id": "gates/audit", "result": "pass"},
    {"id": "gates/secrets", "result": "pass"}
  ]
}' ]
}
check "four successful jobs print a pass for each rule and each case" every_job_passes

order_does_not_matter() {
  run secrets=success audit=success test=success lint=success
  exits 0 && has '"ruby-standards/BASE-3", "result": "pass"'
}
check "the jobs may come in any order" order_does_not_matter

failure_fails() {
  run lint=success test=failure audit=success secrets=success
  exits 0 && has '"ruby-standards/BASE-4", "result": "fail", "output": "the test job failed' &&
    has '"gates/test", "result": "fail"'
}
check "a failed job fails its rule and its case" failure_fails

skipped_is_not_run() {
  run lint=success test=success audit=skipped secrets=cancelled
  exits 0 && has '"ruby-standards/BASE-5", "result": "not_run", "code": "ruby-standards::jobs::skipped"' &&
    has '"gates/secrets", "result": "not_run", "code": "ruby-standards::jobs::cancelled"'
}
check "a skipped or cancelled job is not_run with its code" skipped_is_not_run

valid_json() {
  run lint=failure test=skipped audit=cancelled secrets=success
  exits 0 && python3 -I -c 'import json,sys; d=json.load(sys.stdin); assert len(d["rules"]) == 8' <"$out"
}
check "the output is JSON with eight entries" valid_json

unknown_job_refused() {
  run lint=success test=success audit=success secrets=success deploy=success
  exits 2 && silent && says "the job 'deploy' judges nothing"
}
check "an unknown job is refused" unknown_job_refused

unknown_result_refused() {
  run lint=success test=success audit=success secrets=neutral
  exits 2 && silent && says "the job 'secrets' has the result 'neutral'"
}
check "an unknown result is refused" unknown_result_refused

missing_job_refused() {
  run lint=success test=success audit=success
  exits 2 && silent && says "the job 'secrets' has no result"
}
check "a missing job is refused" missing_job_refused

repeated_job_refused() {
  run lint=success lint=success test=success audit=success secrets=success
  exits 2 && silent && says "the job 'lint' is given twice"
}
check "a job given twice is refused" repeated_job_refused

environment_does_not_stand_in() {
  result_secrets=success run lint=success test=success audit=success
  exits 2 && silent && says "the job 'secrets' has no result"
}
check "a result in the environment does not stand in for a missing job" \
  environment_does_not_stand_in

environment_twin_passes() {
  result_secrets=failure run lint=success test=success audit=success secrets=success
  exits 0 && has '"gates/secrets", "result": "pass"'
}
check "a result in the environment does not override a given job" \
  environment_twin_passes

exit "$failed"
