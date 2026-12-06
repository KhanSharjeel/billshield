-- BillShield MySQL 8.0 Database Schema
CREATE DATABASE IF NOT EXISTS billshield_db;
USE billshield_db;

CREATE TABLE IF NOT EXISTS saved_bills (
    id INT AUTO_INCREMENT PRIMARY KEY,
    disco_code VARCHAR(32) NOT NULL,
    total_units DOUBLE NOT NULL,
    peak_units DOUBLE NOT NULL,
    total_bill_pkr DOUBLE NOT NULL,
    is_protected TINYINT(1) NOT NULL DEFAULT 1,
    meter_type VARCHAR(32) NOT NULL DEFAULT 'Single-Phase',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS appliances (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(128) NOT NULL,
    wattage DOUBLE NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    daily_hours DOUBLE NOT NULL DEFAULT 1.0,
    is_peak TINYINT(1) NOT NULL DEFAULT 0
);
