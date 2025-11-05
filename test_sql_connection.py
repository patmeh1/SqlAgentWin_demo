"""
Test local SQL Server connection with Windows Authentication
"""
import pyodbc
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

sql_server = os.getenv('SQL_SERVER', 'localhost')
sql_database = os.getenv('SQL_DATABASE', 'Northwind')
sql_username = os.getenv('SQL_USERNAME', '')
sql_password = os.getenv('SQL_PASSWORD', '')
auth_type = os.getenv('SQL_AUTH_TYPE', 'windows').lower()

print("=" * 60)
print(f"SQL Server Connection Test ({auth_type.upper()} Authentication)")
print("=" * 60)
print(f"Server: {sql_server}")
print(f"Database: {sql_database}")
if auth_type == 'sql':
    print(f"Username: {sql_username}")
print("=" * 60)

# Get available drivers
drivers = [d for d in pyodbc.drivers() if 'SQL Server' in d]
print(f"\nAvailable SQL Server drivers: {drivers}")

if not drivers:
    print("\n❌ No SQL Server ODBC drivers found!")
    print("Please install ODBC Driver 18 for SQL Server")
    exit(1)

# Use the best available driver
preferred_drivers = ['ODBC Driver 18 for SQL Server', 'ODBC Driver 17 for SQL Server', 'SQL Server']
driver = next((d for d in preferred_drivers if d in drivers), drivers[0])
print(f"Using driver: {driver}")

# Try to connect
try:
    print("\nTesting connection...")
    
    if auth_type == 'windows':
        connection_string = (
            f"Driver={{{driver}}};"
            f"Server={sql_server};"
            f"Trusted_Connection=yes;"
            f"TrustServerCertificate=yes;"
        )
    elif auth_type == 'sql':
        connection_string = (
            f"Driver={{{driver}}};"
            f"Server={sql_server};"
            f"Database={sql_database};"
            f"Uid={sql_username};"
            f"Pwd={sql_password};"
            f"Encrypt=yes;"
            f"TrustServerCertificate=no;"
        )
    else:
        print(f"❌ Unknown auth type: {auth_type}")
        exit(1)
    
    conn = pyodbc.connect(connection_string)
    cursor = conn.cursor()
    
    # Test basic query
    cursor.execute("SELECT @@VERSION")
    version = cursor.fetchone()[0]
    print("\n✅ Connection successful!")
    print(f"\nSQL Server Version:")
    print(version[:100] + "...")
    
    # Check if Northwind database exists
    cursor.execute("SELECT name FROM sys.databases WHERE name = ?", sql_database)
    db_exists = cursor.fetchone()
    
    print(f"\n{'✅' if db_exists else '❌'} Database '{sql_database}' {'exists' if db_exists else 'does NOT exist'}")
    
    if not db_exists:
        print("\n⚠️  The Northwind database needs to be created.")
        print("\nTo create it, run:")
        print(f"  cd scripts")
        print(f"  powershell -ExecutionPolicy Bypass -File .\\setup_local_database.ps1")
        print("\nOr manually:")
        print(f"  sqlcmd -S {sql_server} -E -i database\\northwind.sql")
    else:
        # Try to query a table
        try:
            cursor.execute(f"USE {sql_database}; SELECT COUNT(*) as TableCount FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE = 'BASE TABLE'")
            table_count = cursor.fetchone()[0]
            print(f"✅ Database has {table_count} tables")
            
            # List some tables
            cursor.execute(f"USE {sql_database}; SELECT TOP 5 TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE = 'BASE TABLE' ORDER BY TABLE_NAME")
            tables = cursor.fetchall()
            print("\nSample tables:")
            for table in tables:
                print(f"  - {table[0]}")
            
            print("\n✅ Your local SQL Server is ready!")
            print("\nYou can now run the application:")
            print("  python app.py")
            
        except Exception as e:
            print(f"\n⚠️  Error querying database: {e}")
    
    cursor.close()
    conn.close()
    
except pyodbc.Error as e:
    print(f"\n❌ Connection failed!")
    print(f"Error: {e}")
    print("\n🔍 Common issues:")
    print("  1. SQL Server service not running")
    print("  2. Wrong server name - try these:")
    print("     - localhost")
    print("     - .\\SQLEXPRESS")
    print("     - (localdb)\\MSSQLLocalDB")
    print("  3. Windows Authentication not enabled")
    print("  4. Current Windows user doesn't have access")
    print("\n💡 To check SQL Server instances:")
    print("  Get-Service -Name 'MSSQL*'")
    print("  or")
    print("  Get-Service -Name 'SQL*'")
except Exception as e:
    print(f"\n❌ Unexpected error: {e}")
