-- The shop's own database. The indexes are ones a real shop would have:
-- find orders by date, and find one customer's orders.
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id          BIGINT UNSIGNED NOT NULL PRIMARY KEY,
  customer_id INT UNSIGNED NOT NULL,
  created_at  DATETIME NOT NULL,
  status      VARCHAR(20) NOT NULL,
  country     CHAR(2) NOT NULL,
  total       DECIMAL(10,2) NOT NULL,
  KEY by_date (created_at),
  KEY by_customer (customer_id)
);
