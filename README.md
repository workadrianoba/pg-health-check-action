# PostgreSQL health check action

Runs [pg-health-check](https://github.com/workadrianoba/pg-health-check) against a PostgreSQL
database from a GitHub Actions workflow. The job fails when the database has problems: blocked
sessions, transactions left idle, transaction ID wraparound getting close, too many dead rows,
replication lag, duplicate indexes and more.

Typical uses:

- a scheduled workflow that checks a staging or production database every hour and turns red
  when something needs attention;
- a check after running migrations in CI.

The check connects with a read-only session and a `statement_timeout`, and the built-in
`pg_monitor` role is enough.

## Usage

```yaml
name: database health

on:
  schedule:
    - cron: "0 * * * *"
  workflow_dispatch:

jobs:
  health:
    runs-on: ubuntu-latest   # or a self-hosted runner that can reach the database
    steps:
      - uses: workadrianoba/pg-health-check-action@v1
        with:
          dsn: ${{ secrets.PG_HEALTH_DSN }}   # postgresql://monitor:...@db.example.com:5432/app
```

The job summary shows the result, and the full HTML report is uploaded as the
`pg-health-report` artifact.

## Inputs

| Input | Default | Description |
|---|---|---|
| `dsn` | (required) | libpq connection URI. Keep it in a secret. |
| `thresholds` | | One `NAME=WARN[:CRIT]` per line, overriding the defaults |
| `exclude` | | Checks to skip, separated by spaces, commas or new lines |
| `fail-on` | `warning` | `warning`, `critical` or `never` |
| `report` | `true` | Build the HTML report and upload it as an artifact |
| `version` | `0.2.0` | pg-health-check version from PyPI, or `latest` |
| `python-version` | `3.12` | Python used to run the tool |

Example with custom thresholds:

```yaml
      - uses: workadrianoba/pg-health-check-action@v1
        with:
          dsn: ${{ secrets.PG_HEALTH_DSN }}
          fail-on: critical
          thresholds: |
            idle_in_transaction=60:600
            dead_tuples=30:60
          exclude: cache_hit_ratio
```

The checks, their default thresholds and how each value is measured are documented in the
[pg-health-check README](https://github.com/workadrianoba/pg-health-check#monitoring-nagios-icinga-zabbix).

## Outputs

| Output | Description |
|---|---|
| `state` | `OK`, `WARNING`, `CRITICAL` or `UNKNOWN` |
| `exit-code` | `0`, `1`, `2` or `3` (Nagios convention) |
| `report-path` | Path of the HTML report on the runner |

A connection failure is `UNKNOWN` and fails the job with both `fail-on: warning` and
`fail-on: critical`.

## Database user

```sql
CREATE ROLE pghc_monitor LOGIN PASSWORD 'change_me';
GRANT pg_monitor TO pghc_monitor;
```

The runner must reach the database. For a database in a private network, use a self-hosted runner
inside that network instead of opening the database to GitHub-hosted runners.

## Tests

The end-to-end tests of this action run in the
[pg-health-check repository](https://github.com/workadrianoba/pg-health-check/blob/main/.github/workflows/action.yml),
because a repository listed on the GitHub Marketplace cannot contain workflow files.

## License

MIT
