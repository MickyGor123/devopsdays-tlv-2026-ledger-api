#!/usr/bin/env bash
# Turn the JUnit XML written by `npm test` into a unit-test predicate.
# Usage: junit-predicate.sh <junit.xml> <out-predicate.json>
source "$(dirname "$0")/../lib/common.sh"
XML="${1:?junit xml}"; OUT="${2:?out predicate}"
[ -s "$XML" ] || die "no test report at ${XML}"

# node:test writes counts on each <testsuite>, not on <testsuites>: sum them.
sum_attr() { grep -o "<testsuite [^>]*>" "$XML" | grep -o " $1=\"[0-9]*\"" | grep -o '[0-9]*' | paste -sd+ - | bc; }
TESTS="$(sum_attr tests)"; FAILURES="$(sum_attr failures)"; SKIPPED="$(sum_attr skipped)"
: "${TESTS:=0}" "${FAILURES:=0}" "${SKIPPED:=0}"
# Fail closed: a report with no tests is not evidence that tests passed.
[ "$TESTS" -gt 0 ] || die "test report ${XML} contains no tests"

jq -n --argjson tests "$TESTS" --argjson failed "$FAILURES" --argjson skipped "$SKIPPED" \
  '{tool:"node:test", tests:$tests, failed:$failed, skipped:$skipped, passed:($tests-$failed-$skipped)}' > "$OUT"
echo "[lab] unit tests: ${TESTS} total, ${FAILURES} failed"
