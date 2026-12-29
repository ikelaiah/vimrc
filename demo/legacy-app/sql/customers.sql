CREATE VIEW active_customers AS
SELECT customer_id, name
FROM customers
WHERE active = 1;

SELECT name FROM active_customers WHERE customer_id = :customer_id;
