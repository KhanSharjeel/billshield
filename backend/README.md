# BillShield Local Flask & MySQL 8.0 Sync Backend

Lightweight REST API backend for synchronizing BillShield electricity bill simulations with a local MySQL 8.0 database (`billshield_db`).

## Setup & Running Instructions

### 1. Database Initialization
Ensure MySQL Server 8.0 is running on `localhost:3306`, then run:
```bash
mysql -u root -p < schema.sql
```

### 2. Install Dependencies
```bash
pip install -r requirements.txt
```

### 3. Start the Backend API Server
```bash
python app.py
```
The Flask API server will start on `http://localhost:5000` (or `http://0.0.0.0:5000`).

### Environment Variables (Optional)
- `MYSQL_HOST` (default: `localhost`)
- `MYSQL_USER` (default: `root`)
- `MYSQL_PASSWORD` (default: ``)
- `MYSQL_DB` (default: `billshield_db`)
- `MYSQL_PORT` (default: `3306`)
- `PORT` (default: `5000`)
