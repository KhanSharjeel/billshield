import os
from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
from mysql.connector import Error

app = Flask(__name__)
CORS(app)

# Database Configuration via environment variables
DB_HOST = os.environ.get('MYSQL_HOST', 'localhost')
DB_USER = os.environ.get('MYSQL_USER', 'root')
DB_PASSWORD = os.environ.get('MYSQL_PASSWORD', '')
DB_NAME = os.environ.get('MYSQL_DB', 'billshield_db')
DB_PORT = int(os.environ.get('MYSQL_PORT', 3306))

def get_db_connection():
    return mysql.connector.connect(
        host=DB_HOST,
        user=DB_USER,
        password=DB_PASSWORD,
        database=DB_NAME,
        port=DB_PORT
    )

@app.route('/health', methods=['GET'])
def health():
    try:
        conn = get_db_connection()
        if conn.is_connected():
            conn.close()
            return jsonify({'status': 'ok', 'database': 'connected'}), 200
    except Exception as e:
        return jsonify({'status': 'ok', 'database': 'offline', 'error': str(e)}), 200

@app.route('/bills', methods=['GET'])
def get_bills():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute('''
            SELECT id, disco_code, total_units, peak_units, total_bill_pkr,
                   is_protected, meter_type, created_at
            FROM saved_bills
            ORDER BY id DESC
        ''')
        rows = cursor.fetchall()

        bills = []
        for row in rows:
            bills.append({
                'id': row['id'],
                'provider': row['disco_code'],
                'totalUnits': float(row['total_units']),
                'peakUnits': float(row['peak_units']),
                'offPeakUnits': float(row['total_units']) - float(row['peak_units']),
                'totalBill': float(row['total_bill_pkr']),
                'isProtected': bool(row['is_protected']),
                'isThreePhase': row['meter_type'] == 'Three-Phase',
                'timestamp': row['created_at'].isoformat() if row['created_at'] else None
            })

        cursor.close()
        conn.close()
        return jsonify(bills), 200
    except Error as e:
        return jsonify({'error': str(e)}), 500

@app.route('/bills', methods=['POST'])
def create_bill():
    try:
        data = request.get_json() or {}
        provider = data.get('provider', 'IESCO')
        total_units = float(data.get('totalUnits', 0.0))
        peak_units = float(data.get('peakUnits', 0.0))
        total_bill = float(data.get('totalBill', 0.0))
        is_protected = 1 if data.get('isProtected', True) else 0
        is_three_phase = data.get('isThreePhase', False)
        meter_type = 'Three-Phase' if is_three_phase else 'Single-Phase'

        conn = get_db_connection()
        cursor = conn.cursor()
        query = '''
            INSERT INTO saved_bills
            (disco_code, total_units, peak_units, total_bill_pkr, is_protected, meter_type)
            VALUES (%s, %s, %s, %s, %s, %s)
        '''
        cursor.execute(query, (provider, total_units, peak_units, total_bill, is_protected, meter_type))
        conn.commit()
        new_id = cursor.lastrowid
        cursor.close()
        conn.close()

        return jsonify({'status': 'created', 'id': new_id}), 201
    except Error as e:
        return jsonify({'error': str(e)}), 500

@app.route('/bills/<int:bill_id>', methods=['DELETE'])
def delete_bill(bill_id):
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute('DELETE FROM saved_bills WHERE id = %s', (bill_id,))
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'status': 'deleted', 'id': bill_id}), 200
    except Error as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=True)
