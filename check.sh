#!/usr/bin/env bash
# Runs pghc check (and optionally the HTML report) and writes step outputs and the job summary.
# Inputs come from environment variables so user-supplied values never become shell code.
set -uo pipefail

out_file="${GITHUB_OUTPUT:-/dev/null}"
summary_file="${GITHUB_STEP_SUMMARY:-/dev/null}"
report_dir="${RUNNER_TEMP:-${TMPDIR:-/tmp}}"

args=()
while IFS= read -r line; do
  line="$(printf '%s' "$line" | tr -d '[:space:]')"
  [ -n "$line" ] && args+=(--threshold "$line")
done <<< "${PGHC_THRESHOLDS:-}"
for name in $(printf '%s' "${PGHC_EXCLUDE:-}" | tr ',\n' '  '); do
  args+=(--exclude "$name")
done

output="$(pghc check -d "$PGHC_DSN" "${args[@]}" 2>&1)"
code=$?
printf '%s\n' "$output"

first_line="$(printf '%s\n' "$output" | head -n 1)"
state="$(printf '%s' "$first_line" | awk '{print $2}')"
case "$state" in OK|WARNING|CRITICAL|UNKNOWN) ;; *) state="UNKNOWN"; code=3 ;; esac

report_path=""
if [ "${PGHC_REPORT:-true}" = "true" ]; then
  report_path="$report_dir/pg-health-report.html"
  if ! pghc run -d "$PGHC_DSN" --format html -o "$report_path" >/dev/null 2>&1; then
    # pghc run exits 1 when a check errored but still writes the report.
    [ -s "$report_path" ] || report_path=""
  fi
fi

{
  echo "state=$state"
  echo "exit-code=$code"
  echo "report-path=$report_path"
} >> "$out_file"

{
  echo "### PostgreSQL health: $state"
  echo
  echo '```'
  printf '%s\n' "$output" | sed 's/ | .*//'
  echo '```'
  if [ -n "$report_path" ]; then
    echo
    echo "Full report: artifact **pg-health-report**."
  fi
} >> "$summary_file"

exit 0
