"""
Check available ODBC drivers for SQL Server
"""
import pyodbc

print("=" * 60)
print("Available ODBC Drivers")
print("=" * 60)

all_drivers = pyodbc.drivers()
sql_drivers = [d for d in all_drivers if 'SQL Server' in d]

if sql_drivers:
    print("\n✅ SQL Server ODBC Drivers Found:")
    for i, driver in enumerate(sql_drivers, 1):
        print(f"  {i}. {driver}")
    print("\n✅ Your application will work with these drivers!")
else:
    print("\n❌ No SQL Server ODBC drivers found!")
    print("\n📥 Please install ODBC Driver 18 for SQL Server:")
    print("   Download: https://learn.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server")
    print("   Or see: INSTALL_ODBC_DRIVER.md for detailed instructions")

print("\n" + "=" * 60)
print("All Available ODBC Drivers:")
print("=" * 60)
for driver in sorted(all_drivers):
    print(f"  - {driver}")
