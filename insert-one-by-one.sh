#!/bin/bash
# Send 50 orders to ClickHouse, one insert each, and stop at the first error.
cd "$(dirname "$0")" || exit 1
docker compose exec -T clickhouse bash -c '
for i in $(seq 1 50); do
  out=$(clickhouse-client -d shop \
    -q "INSERT INTO live_orders VALUES ($i, $((i % 7 + 1)), now(), 19.99)" 2>&1 </dev/null) \
    || { echo "Order $i was refused:"; echo "$out" | head -4; exit 0; }
done
echo "All 50 orders were accepted."'
