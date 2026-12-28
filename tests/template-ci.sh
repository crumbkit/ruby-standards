#!/bin/sh
# check calls each test function by name, which shellcheck cannot follow;
# older shellcheck releases name the finding SC2317, newer ones SC2329.
# shellcheck disable=SC2317,SC2329
# Tests the shape of templates/ci.yml and the standards.toml that adoption.md
# tells an application to write. The `compliance` job passes GitHub's `needs`
# to trew's compliance.yml, whose `trew results from-jobs` gives each rule and
# case that a `[[job]]` of standards.toml judges that job's result. Each test
# prints "ok" or "FAIL" with its name, and the script exits 1 when any test
# fails.
set -u
cd "$(dirname "$0")/.." || exit 2
template=templates/ci.yml
out=$(mktemp)
trap 'rm -f "$out"' EXIT
failed=0

# The commit of trew's tag v0.9.0, the one release the template calls.
trew=16e6aa0a8a2824a3da36bc54a9dad624fff3eac2
# The name of the script that applications once copied. The search for it
# leaves out this file, which names it.
script=compliance-results
# GitHub's expression, which the test names as plain text.
needs=$(printf '%s{{ toJSON(needs) }}' '$')

# job <name> prints the lines of the job <name> of the template, from its
# key to the line before the next comment or job.
job() {
  awk -v key="  $1:" '
    $0 == key { inside = 1; print; next }
    inside && /^  [^ ]/ { exit }
    inside { print }
  ' "$template"
}

has() { grep -qF -- "$1" "$out"; }

check() {
  if "$2"; then
    echo "ok   $1"
  else
    echo "FAIL $1"
    sed 's/^/    /' "$out"
    failed=1
  fi
}

compliance_needs_the_jobs() {
  job compliance >"$out"
  has "    needs: [lint, test, audit, secrets]"
}
check "the compliance job needs the lint, test, audit and secrets jobs" \
  compliance_needs_the_jobs

compliance_runs_on_main_whatever_the_results() {
  job compliance >"$out"
  has "!cancelled()" &&
    has "github.event_name != 'pull_request'" &&
    has "github.ref == 'refs/heads/main'" &&
    ! has "needs.results"
}
check "the compliance job runs on main whatever the jobs' results" \
  compliance_runs_on_main_whatever_the_results

compliance_passes_needs() {
  job compliance >"$out"
  has "      needs: $needs" && ! has "results-artifact"
}
check "the compliance job passes toJSON(needs) and no results artifact" \
  compliance_passes_needs

no_results_job() {
  {
    job results
    grep -nF -e "$script" -e results-artifact "$template"
  } >"$out"
  [ ! -s "$out" ]
}
check "the template has no results job and no results artifact" no_results_job

one_trew_release() {
  grep -o 'crumbkit/trew/.github/workflows/compliance.yml@[^ ]*' "$template" |
    sort | uniq -c >"$out"
  [ "$(wc -l <"$out")" -eq 1 ] && has " 2 crumbkit/trew/.github/workflows/compliance.yml@$trew"
}
check "the standards and compliance jobs call trew at the v0.9.0 commit" \
  one_trew_release

no_script() {
  # git grep exits with 1 when it finds nothing, and with more on an error.
  git grep -l -- "$script" -- . ':!tests/template-ci.sh' >"$out"
  [ $? -eq 1 ] && [ ! -e "templates/$script.sh" ]
}
check "no file copies, tests or names the results script" no_script

# The block of adoption.md that holds a [[job]] is the standards.toml that an
# application writes; python3 reads it with tomllib.
adoption_jobs() {
  python3 -I -c '
import json, re, sys, tomllib
fence = chr(96) * 3
blocks = re.findall(fence + r"toml\n(.*?)" + fence, sys.stdin.read(), re.S)
block = next(b for b in blocks if "[[job]]" in b)
block = re.sub(r"(?m)^ {3}", "", block)
document = tomllib.loads(block)
print(document["schema"])
for entry in document["job"]:
    print(entry["name"], json.dumps(entry["judges"]))
' <adoption.md >"$out" 2>&1 && [ "$(cat "$out")" = 'trew/standards/v3
lint ["ruby-standards/BASE-3", "gates/lint"]
test ["ruby-standards/BASE-4", "gates/test"]
audit ["ruby-standards/BASE-5", "gates/audit"]
secrets ["ruby-standards/BASE-6", "gates/secrets"]' ]
}
check "adoption.md gives standards.toml v3 one [[job]] per job with its rule and case" \
  adoption_jobs

exit "$failed"
