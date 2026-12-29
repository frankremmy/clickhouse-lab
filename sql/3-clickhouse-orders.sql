-- The copy for reports. ClickHouse reads the rows straight from MySQL.
-- ORDER BY decides how the rows are sorted on disk.
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id          UInt64,
  customer_id UInt32,
  created_at  DateTime,
  status      LowCardinality(String),
  country     LowCardinality(String),
  total       Decimal(10,2)
) ENGINE = MergeTree
ORDER BY (created_at, id);
INSERT INTO orders SELECT * FROM mysql('mysql:3306', 'shop', 'orders', 'root', 'lab-only');
