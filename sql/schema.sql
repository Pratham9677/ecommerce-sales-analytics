-- schema for the ecommerce sales project
-- run this first before loading data through the notebook (Phase 2)

CREATE DATABASE IF NOT EXISTS ecommerce_sales;
USE ecommerce_sales;

DROP TABLE IF EXISTS monthly_sales;
DROP TABLE IF EXISTS products;

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(50),
    category VARCHAR(50),
    price DECIMAL(10,2),
    review_score DECIMAL(3,1),
    review_count INT
);

CREATE TABLE monthly_sales (
    sale_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT,
    month INT,
    units_sold INT,
    revenue DECIMAL(12,2),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- note: actual rows are inserted from python using sqlalchemy (to_sql), not manually here
