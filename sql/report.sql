SELECT country, COUNT(*) AS orders, SUM(total) AS revenue
FROM orders
WHERE status = 'completed'
GROUP BY country
ORDER BY revenue DESC;
