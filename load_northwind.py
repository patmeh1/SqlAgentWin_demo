"""
Load Northwind Database Schema and Data
Uses Azure AD authentication to connect and execute the SQL script
"""
import os
import pyodbc
from dotenv import load_dotenv
from azure.identity import AzureCliCredential
import struct

# Load environment variables
load_dotenv()

sql_server = os.getenv('SQL_SERVER')
sql_database = os.getenv('SQL_DATABASE')

print("=" * 60)
print("Northwind Database Loader")
print("=" * 60)
print(f"Server: {sql_server}")
print(f"Database: {sql_database}")
print("=" * 60)

# Get Azure AD token
print("\nGetting Azure AD token...")
try:
    credential = AzureCliCredential()
    token = credential.get_token("https://database.windows.net/.default")
    token_bytes = token.token.encode("utf-16-le")
    token_struct = struct.pack(f'<I{len(token_bytes)}s', len(token_bytes), token_bytes)
    print("✅ Token acquired")
except Exception as e:
    print(f"❌ Failed to get Azure AD token: {e}")
    print("\nMake sure you're logged in with: az login")
    exit(1)

# Get available driver
drivers = [d for d in pyodbc.drivers() if 'SQL Server' in d]
preferred_drivers = ['ODBC Driver 18 for SQL Server', 'ODBC Driver 17 for SQL Server']
driver = next((d for d in preferred_drivers if d in drivers), drivers[0] if drivers else None)

if not driver:
    print("❌ No SQL Server ODBC driver found")
    exit(1)

print(f"Using driver: {driver}")

# Build connection string
connection_string = (
    f"Driver={{{driver}}};"
    f"Server=tcp:{sql_server},1433;"
    f"Database={sql_database};"
    f"Encrypt=yes;"
    f"TrustServerCertificate=no;"
    f"Connection Timeout=30;"
)

# Read SQL script
sql_script_path = "database/northwind.sql"
print(f"\nReading SQL script: {sql_script_path}")

if not os.path.exists(sql_script_path):
    print(f"❌ SQL script not found: {sql_script_path}")
    exit(1)

with open(sql_script_path, 'r', encoding='utf-8') as f:
    sql_script = f.read()

print(f"✅ Script loaded ({len(sql_script)} characters)")

# Connect and execute
print("\nConnecting to database...")
try:
    SQL_COPT_SS_ACCESS_TOKEN = 1256
    conn = pyodbc.connect(connection_string, attrs_before={SQL_COPT_SS_ACCESS_TOKEN: token_struct})
    print("✅ Connected")
    
    cursor = conn.cursor()
    
    # Split script into batches (by GO statements)
    print("\nExecuting SQL script...")
    batches = sql_script.split('\nGO\n')
    
    total_batches = len(batches)
    executed = 0
    errors = 0
    
    for i, batch in enumerate(batches, 1):
        batch = batch.strip()
        if not batch or batch.upper() == 'GO':
            continue
        
        try:
            # Skip comments-only batches
            lines = [line.strip() for line in batch.split('\n') if line.strip() and not line.strip().startswith('--')]
            if not lines:
                continue
            
            cursor.execute(batch)
            executed += 1
            
            if executed % 10 == 0:
                print(f"  Progress: {executed}/{total_batches} batches executed...")
                
        except pyodbc.Error as e:
            # Some errors are expected (like "already exists")
            error_msg = str(e)
            if 'already exists' in error_msg.lower() or 'cannot drop' in error_msg.lower():
                pass  # Ignore these
            else:
                errors += 1
                if errors <= 5:  # Only show first 5 errors
                    print(f"  ⚠️  Warning in batch {i}: {error_msg[:100]}...")
    
    conn.commit()
    cursor.close()
    conn.close()
    
    print(f"\n✅ Database loaded successfully!")
    print(f"   Executed: {executed} batches")
    if errors > 0:
        print(f"   Warnings: {errors}")
    
    # Verify tables were created
    print("\nVerifying tables...")
    conn = pyodbc.connect(connection_string, attrs_before={SQL_COPT_SS_ACCESS_TOKEN: token_struct})
    cursor = conn.cursor()
    
    cursor.execute("SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE = 'BASE TABLE' ORDER BY TABLE_NAME")
    tables = [row[0] for row in cursor.fetchall()]
    
    print(f"✅ Found {len(tables)} tables:")
    for table in tables:
        cursor.execute(f"SELECT COUNT(*) FROM [{table}]")
        count = cursor.fetchone()[0]
        print(f"   - {table}: {count} rows")
    
    cursor.close()
    conn.close()
    
    print("\n" + "=" * 60)
    print("✅ Northwind database is ready!")
    print("=" * 60)
    print("\nYou can now use the application to query the database.")
    print("Try questions like:")
    print("  - Show me all products")
    print("  - What are the top 5 most expensive products?")
    print("  - How many customers are in each country?")
    
except pyodbc.Error as e:
    print(f"\n❌ Database error: {e}")
    exit(1)
except Exception as e:
    print(f"\n❌ Error: {e}")
    exit(1)
