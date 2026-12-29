-- A table for orders arriving one at a time.
-- The two limits are far lower than the defaults, and merging is paused, so the
-- problem shows up in seconds instead of after thousands of inserts.
DROP TABLE IF EXISTS live_orders;
CREATE TABLE live_orders (
  id          UInt64,
  customer_id UInt32,
  created_at  DateTime,
  total       Decimal(10,2)
) ENGINE = MergeTree
ORDER BY (created_at, id)
SETTINGS parts_to_delay_insert = 30, parts_to_throw_insert = 30;
SYSTEM STOP MERGES live_orders;
