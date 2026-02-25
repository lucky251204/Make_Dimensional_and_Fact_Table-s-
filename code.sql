-- 1. Definisi Proses Bisnis
-- Analisis Penjualan adalah aktivitas pengumpulan, pengolahan, dan penilaian data transaksi 
-- guna mengukur performa penjualan perusahaan dalam rentang waktu tertentu.

-- 2. Gambaran Umum Bisnis
-- Perusahaan beroperasi dalam bidang distribusi dan penjualan produk kepada pelanggan 
-- dari berbagai negara. Proses dimulai saat pelanggan membuat pesanan (order), 
-- kemudian pesanan tersebut diproses oleh karyawan (employee). 
-- Setiap order dapat mencakup beberapa produk dengan kuantitas tertentu, 
-- harga per unit, serta potongan harga (diskon) apabila ada.

-- 3. Tabel Dimensi
CREATE TABLE dim_customer (
    customer_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id VARCHAR(10),
    company_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(50),
    country VARCHAR(50)
);

CREATE TABLE dim_product (
    product_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id INT,
    product_name VARCHAR(100),
    category_name VARCHAR(100),
    unit_price DECIMAL(10,2),
    discontinued BOOLEAN
);

CREATE TABLE dim_employee (
    employee_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id INT,
    full_name VARCHAR(100),
    title VARCHAR(100),
    city VARCHAR(50),
    country VARCHAR(50)
);

CREATE TABLE dim_date (
    date_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_date DATE,
    day INT,
    month INT,
    quarter INT,
    year INT
);

-- Memasukkan data ke tabel dim_customer
INSERT INTO dim_customer (customer_id, company_name, city, country)
SELECT customer_id, company_name, city, country
FROM customers;

-- Memasukkan data ke tabel dim_product
INSERT INTO dim_product (product_id, product_name, category_name, unit_price)
SELECT p.product_id, p.product_name, c.category_name, p.unit_price
FROM products p
JOIN categories c ON p.category_id = c.category_id;

-- Memasukkan data ke tabel dim_employee
INSERT INTO dim_employee (employee_id, full_name, title)
SELECT employee_id, first_name || ' ' || last_name, title
FROM employees;

-- Memasukkan data ke tabel dim_date
INSERT INTO dim_date (full_date, day, month, year)
SELECT DISTINCT
    order_date,
    EXTRACT(DAY FROM order_date),
    EXTRACT(MONTH FROM order_date),
    EXTRACT(YEAR FROM order_date)
FROM public.orders;


-- 4. Tabel Fakta
CREATE TABLE fact_sales (
    sales_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    date_key INT,
    customer_key INT,
    product_key INT,
    employee_key INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    discount DECIMAL(4,2),
    total_sales DECIMAL(12,2),

    FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    FOREIGN KEY (product_key) REFERENCES dim_product(product_key),
    FOREIGN KEY (employee_key) REFERENCES dim_employee(employee_key)
);

-- Mengisi tabel fact_sales dari data transaksi
INSERT INTO fact_sales (
    date_key,
    customer_key,
    product_key,
    employee_key,
    quantity,
    unit_price,
    discount,
    total_sales
)
SELECT
    dd.date_key,
    dc.customer_key,
    dp.product_key,
    de.employee_key,
    od.quantity,
    od.unit_price,
    od.discount,
    (od.quantity * od.unit_price * (1 - od.discount)) AS total_sales
FROM orders o
JOIN order_details od ON o.order_id = od.order_id
JOIN dim_customer dc ON o.customer_id = dc.customer_id
JOIN dim_employee de ON o.employee_id = de.employee_id
JOIN dim_product dp ON od.product_id = dp.product_id
JOIN dim_date dd ON o.order_date = dd.full_date;


-- 5. View OLAP
-- View ini dibuat untuk mempermudah analisis multidimensi (OLAP)
-- dengan menggabungkan tabel fakta dan seluruh tabel dimensi.

CREATE VIEW KLP05_KLSD AS
SELECT 
    dd.full_date,
    dd.month,
    dd.year,
    
    dc.company_name,
    dc.country,
    
    dp.product_name,
    dp.category_name,
    
    de.full_name AS employee_name,
    
    fs.quantity,
    fs.unit_price,
    fs.discount,
    fs.total_sales

FROM fact_sales fs
JOIN dim_date dd ON fs.date_key = dd.date_key
JOIN dim_customer dc ON fs.customer_key = dc.customer_key
JOIN dim_product dp ON fs.product_key = dp.product_key
JOIN dim_employee de ON fs.employee_key = de.employee_key;
