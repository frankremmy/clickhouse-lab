#!/bin/bash
# Run a query in ClickHouse:  ./ch "SELECT 1"   or   ./ch < file.sql
cd "$(dirname "$0")" || exit 1
if [ $# -gt 0 ]; then
  docker compose exec -T clickhouse clickhouse-client --user lab --password lab-only -d shop --time --format PrettyCompactMonoBlock -q "$1" </dev/null 2>&1 \
    | sed -E 's/^([0-9]+\.[0-9]{3})$/Time: \1 sec/'
else
  docker compose exec -T clickhouse clickhouse-client --user lab --password lab-only -d shop --multiquery --format PrettyCompactMonoBlock
fi
