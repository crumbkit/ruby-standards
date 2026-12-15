#!/bin/sh
# Turns the results of the `lint`, `test`, `audit` and `secrets` jobs of
# templates/ci.yml into a trew/results/v1 document on standard output. An
# application copies it to scripts/compliance-results.sh, and its CI's
# `results` job runs it with each job's result, as GitHub Actions reports it
# in `needs`:
#
#   sh scripts/compliance-results.sh lint=success test=success \
#     audit=failure secrets=success
#
# Each job gives its rule of this standard a result, and is the case
# `gates/<job>` of the suite `gates` that the application's standards.toml
# declares:
#
#   lint     ruby-standards/BASE-3
#   test     ruby-standards/BASE-4
#   audit    ruby-standards/BASE-5
#   secrets  ruby-standards/BASE-6
#
# `success` is `pass`, `failure` is `fail`, and `cancelled` and `skipped`
# are `not_run` with the code `ruby-standards::jobs::<result>`.
# The script refuses an unknown job, an unknown result, and a job that is
# missing or given twice: it exits with 2, says why on standard error and
# prints nothing on standard output. Every string it prints is fixed, so it
# needs no JSON escaping.
set -eu

jobs="lint test audit secrets"

refuse() {
  echo "compliance-results: $1" >&2
  exit 2
}

# rule_of <job> prints the rule the job judges.
rule_of() {
  case "$1" in
    lint) echo ruby-standards/BASE-3 ;;
    test) echo ruby-standards/BASE-4 ;;
    audit) echo ruby-standards/BASE-5 ;;
    secrets) echo ruby-standards/BASE-6 ;;
  esac
}

# A result inherited from the environment would stand in for a missing
# argument, so only the arguments set them.
for job in $jobs; do
  unset "result_$job"
done

for argument in "$@"; do
  job="${argument%%=*}"
  result="${argument#*=}"
  case "$job" in
    lint | test | audit | secrets) ;;
    *) refuse "the job '$job' judges nothing; the jobs are: $jobs" ;;
  esac
  if eval "[ -n \"\${result_$job+set}\" ]"; then
    refuse "the job '$job' is given twice"
  fi
  case "$result" in
    success | failure | cancelled | skipped) ;;
    *) refuse "the job '$job' has the result '$result'; a result is success, failure, cancelled or skipped" ;;
  esac
  eval "result_$job=\$result"
done

for job in $jobs; do
  if eval "[ -z \"\${result_$job+set}\" ]"; then
    refuse "the job '$job' has no result; give $job=<result>"
  fi
done

# Prints the entry of the rule or case `$1` that the job `$2` judged with `$3`.
entry() {
  case "$3" in
    success) echo "{\"id\": \"$1\", \"result\": \"pass\"}" ;;
    failure) echo "{\"id\": \"$1\", \"result\": \"fail\", \"output\": \"the $2 job failed; its log in this workflow run says why\"}" ;;
    *) echo "{\"id\": \"$1\", \"result\": \"not_run\", \"code\": \"ruby-standards::jobs::$3\", \"message\": \"The $2 job was $3, so this run did not judge it.\"}" ;;
  esac
}

entries=""
add() {
  entries="$entries${entries:+,
}    $1"
}

for job in $jobs; do
  eval "result=\$result_$job"
  add "$(entry "$(rule_of "$job")" "$job" "$result")"
done
for job in $jobs; do
  eval "result=\$result_$job"
  add "$(entry "gates/$job" "$job" "$result")"
done

printf '{\n  "schema": "trew/results/v1",\n  "rules": [\n%s\n  ]\n}\n' "$entries"
