-- Make 5 million orders over two years (2025 and 2026) and write them into MySQL.
-- cityHash64 gives the same "random" values every time, so the data is repeatable.
INSERT INTO FUNCTION mysql('mysql:3306', 'shop', 'orders', 'root', 'lab-only')
SELECT
  number + 1 AS id,
  cityHash64(number, 'customer') % 200000 + 1 AS customer_id,
  toDateTime('2025-01-01 00:00:00') + intDiv(number * 63072000, 5000000) AS created_at,
  ['completed','completed','completed','completed','completed','completed','completed','processing','refunded','cancelled'][cityHash64(number, 'status') % 10 + 1] AS status,
  ['MT','IT','DE','FR','ES','NL','IE','GB','PL','SE'][cityHash64(number, 'country') % 10 + 1] AS country,
  toDecimal64((cityHash64(number, 'total') % 30000 + 500) / 100, 2) AS total
FROM numbers(5000000);
