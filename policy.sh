#!/usr/bin/env bash
set -u
case "${FAIL_ON:-warning}" in
  never)    exit 0 ;;
  critical) fail_codes="2 3" ;;
  warning)  fail_codes="1 2 3" ;;
  *) echo "::error::fail-on must be warning, critical or never (got '${FAIL_ON}')"; exit 1 ;;
esac
for c in $fail_codes; do
  if [ "${CODE:-3}" = "$c" ]; then
    echo "::error::PostgreSQL health check returned ${STATE:-UNKNOWN} (fail-on: ${FAIL_ON})"
    exit 1
  fi
done
echo "PostgreSQL health check: ${STATE:-UNKNOWN}"
