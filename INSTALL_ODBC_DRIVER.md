# Installing ODBC Driver for SQL Server on Windows

## Option 1: Download and Install ODBC Driver 18 (Recommended)

1. **Download the installer**:
   - Visit: https://learn.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server
   - Download: **ODBC Driver 18 for SQL Server** (Windows x64)

2. **Run the installer**:
   - Double-click the downloaded `.msi` file
   - Follow the installation wizard
   - Accept the license terms
   - Complete the installation

3. **Restart your terminal** (or VS Code) after installation

## Option 2: Use Windows Package Manager (winget)

Open PowerShell as Administrator and run:

```powershell
winget install Microsoft.SQLServerODBCDriver
```

## Option 3: Use Chocolatey (if installed)

```powershell
choco install sqlserver-odbcdriver
```

## Verify Installation

After installation, verify the driver is installed:

```powershell
Get-OdbcDriver | Where-Object {$_.Name -like "*SQL Server*"}
```

You should see output like:
```
Name                           Platform
----                           --------
ODBC Driver 18 for SQL Server  64-bit
```

## After Installation

1. Restart your terminal or VS Code
2. Run `python app.py` again
3. The application should now work correctly

## Troubleshooting

If you have an older driver version (13, 17), the application will automatically try to use it.
However, ODBC Driver 18 is recommended for the latest features and security.
