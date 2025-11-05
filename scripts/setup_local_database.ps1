# Setup Northwind Database on Local SQL Server
# This script helps you set up the Northwind database

param(
    [string]$ServerName = "localhost",
    [string]$DatabaseName = "Northwind"
)

Write-Host "=== Northwind Database Setup for Local SQL Server ===" -ForegroundColor Cyan
Write-Host ""

# Check if sqlcmd is available
try {
    sqlcmd -? | Out-Null
    Write-Host "✅ sqlcmd found" -ForegroundColor Green
} catch {
    Write-Host "❌ sqlcmd not found. Please install SQL Server Command Line Tools." -ForegroundColor Red
    Write-Host "Download: https://learn.microsoft.com/en-us/sql/tools/sqlcmd/sqlcmd-utility" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Alternative: Use SQL Server Management Studio (SSMS) or Azure Data Studio" -ForegroundColor Yellow
    Write-Host "  1. Open SSMS or Azure Data Studio" -ForegroundColor White
    Write-Host "  2. Connect to your local SQL Server" -ForegroundColor White
    Write-Host "  3. Open the file: database\northwind.sql" -ForegroundColor White
    Write-Host "  4. Execute the script" -ForegroundColor White
    exit 1
}

Write-Host ""
Write-Host "Server: $ServerName" -ForegroundColor Yellow
Write-Host "Database: $DatabaseName" -ForegroundColor Yellow
Write-Host ""
Write-Host "This will create the Northwind database using Windows Authentication." -ForegroundColor White
Write-Host ""

$confirm = Read-Host "Continue? (Y/N)"
if ($confirm -ne "Y" -and $confirm -ne "y") {
    Write-Host "Setup cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "Creating Northwind database..." -ForegroundColor Cyan

# Path to the Northwind SQL script
$scriptPath = Join-Path $PSScriptRoot "..\database\northwind.sql"

if (-not (Test-Path $scriptPath)) {
    Write-Host "❌ Error: northwind.sql not found at: $scriptPath" -ForegroundColor Red
    exit 1
}

# Execute the SQL script
try {
    Write-Host "Executing SQL script..." -ForegroundColor Cyan
    sqlcmd -S $ServerName -E -i $scriptPath
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Northwind database created successfully!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Next steps:" -ForegroundColor Yellow
        Write-Host "  1. Verify the database is created: sqlcmd -S $ServerName -E -Q `"SELECT name FROM sys.databases WHERE name='Northwind'`"" -ForegroundColor White
        Write-Host "  2. Update your .env file if needed (SQL_SERVER=$ServerName)" -ForegroundColor White
        Write-Host "  3. Run your Flask application: python app.py" -ForegroundColor White
    } else {
        Write-Host ""
        Write-Host "❌ Error creating database. Exit code: $LASTEXITCODE" -ForegroundColor Red
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Common issues:" -ForegroundColor Yellow
    Write-Host "  - SQL Server service not running" -ForegroundColor White
    Write-Host "  - Incorrect server name (try '.\SQLEXPRESS' or '(localdb)\MSSQLLocalDB')" -ForegroundColor White
    Write-Host "  - Insufficient permissions" -ForegroundColor White
}
