-- Run all scripts from the repository root, in this order: 01, 02, 03, 05, 04.
--   mysql --local-infile=1 -u root -p < sql/01_create_database.sql
CREATE DATABASE IF NOT EXISTS retail_customer_analytics CHARACTER SET utf8mb4;
