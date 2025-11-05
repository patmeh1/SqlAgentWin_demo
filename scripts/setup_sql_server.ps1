# Azure SQL Agent Demo - Infrastructure Setup Script for PowerShell
# This script creates Azure SQL Server and Database for the SQL Agent demo

# Configuration
$RESOURCE_GROUP = "NYP_sql_agent"
$LOCATION = "eastus2"
$TIMESTAMP = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$SQL_SERVER_NAME = "nyp-sql-server-$TIMESTAMP"
$SQL_DB_NAME = "Northwind"
$SQL_ADMIN_USER = "sqladmin"

Write-Host "=== Azure SQL Agent Demo - SQL Server Setup ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script will create the following resources:" -ForegroundColor Yellow
Write-Host "  - Resource Group: $RESOURCE_GROUP"
Write-Host "  - Location: $LOCATION"
Write-Host "  - SQL Server: $SQL_SERVER_NAME"
Write-Host "  - SQL Database: $SQL_DB_NAME"
Write-Host ""

# Check if Azure CLI is installed
try {
    az --version | Out-Null
} catch {
    Write-Host "Error: Azure CLI is not installed. Please install it first." -ForegroundColor Red
    Write-Host "Visit: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli" -ForegroundColor Yellow
    exit 1
}

# Check if logged in to Azure
Write-Host "Checking Azure login status..." -ForegroundColor Cyan
try {
    $account = az account show 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Not logged in to Azure. Please log in..." -ForegroundColor Yellow
        az login
    }
} catch {
    Write-Host "Error checking Azure login. Attempting to log in..." -ForegroundColor Yellow
    az login
}

# Get subscription ID
$SUBSCRIPTION_ID = az account show --query id -o tsv
Write-Host "Using subscription: $SUBSCRIPTION_ID" -ForegroundColor Green
Write-Host ""

# Prompt for SQL password
$SQL_ADMIN_PASSWORD = Read-Host "Enter SQL Admin Password (min 8 chars, must include uppercase, lowercase, number, and special char)" -AsSecureString
$SQL_ADMIN_PASSWORD_PLAIN = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto([System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SQL_ADMIN_PASSWORD))
Write-Host ""

# Check if resource group exists
Write-Host "Checking if resource group exists..." -ForegroundColor Cyan
$rgExists = az group exists --name $RESOURCE_GROUP
if ($rgExists -eq "false") {
    Write-Host "Creating resource group..." -ForegroundColor Cyan
    az group create --name $RESOURCE_GROUP --location $LOCATION --output table
} else {
    Write-Host "Resource group already exists." -ForegroundColor Green
}

# Create SQL Server
Write-Host ""
Write-Host "Creating SQL Server..." -ForegroundColor Cyan
az sql server create `
    --name $SQL_SERVER_NAME `
    --resource-group $RESOURCE_GROUP `
    --location $LOCATION `
    --admin-user $SQL_ADMIN_USER `
    --admin-password $SQL_ADMIN_PASSWORD_PLAIN `
    --output table

if ($LASTEXITCODE -ne 0) {
    Write-Host "Error creating SQL Server. Exiting..." -ForegroundColor Red
    exit 1
}

# Configure SQL Server firewall to allow Azure services
Write-Host ""
Write-Host "Configuring SQL Server firewall..." -ForegroundColor Cyan
az sql server firewall-rule create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name "AllowAzureServices" `
    --start-ip-address 0.0.0.0 `
    --end-ip-address 0.0.0.0 `
    --output table

# Get client IP and add firewall rule
Write-Host ""
Write-Host "Adding your client IP to firewall..." -ForegroundColor Cyan
$CLIENT_IP = (Invoke-WebRequest -Uri "https://api.ipify.org" -UseBasicParsing).Content
Write-Host "Your IP address: $CLIENT_IP" -ForegroundColor Yellow
az sql server firewall-rule create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name "ClientIP" `
    --start-ip-address $CLIENT_IP `
    --end-ip-address $CLIENT_IP `
    --output table

# Create SQL Database
Write-Host ""
Write-Host "Creating SQL Database..." -ForegroundColor Cyan
az sql db create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name $SQL_DB_NAME `
    --service-objective Basic `
    --backup-storage-redundancy Local `
    --output table

if ($LASTEXITCODE -ne 0) {
    Write-Host "Error creating SQL Database. Exiting..." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "SQL Database created successfully!" -ForegroundColor Green
Write-Host ""

# Update .env file
Write-Host "Updating .env file with SQL Server configuration..." -ForegroundColor Cyan
$envPath = Join-Path $PSScriptRoot "..\..env"

# Read existing .env file
$envContent = Get-Content $envPath -Raw

# Update SQL Server settings
$envContent = $envContent -replace 'SQL_SERVER=.*', "SQL_SERVER=$SQL_SERVER_NAME.database.windows.net"
$envContent = $envContent -replace 'SQL_DATABASE=.*', "SQL_DATABASE=$SQL_DB_NAME"
$envContent = $envContent -replace 'SQL_USERNAME=.*', "SQL_USERNAME=$SQL_ADMIN_USER"
$envContent = $envContent -replace 'SQL_PASSWORD=.*', "SQL_PASSWORD=$SQL_ADMIN_PASSWORD_PLAIN"

# Save updated .env file
$envContent | Set-Content $envPath -NoNewline

Write-Host ""
Write-Host "=== Summary ===" -ForegroundColor Cyan
Write-Host "Resource Group: $RESOURCE_GROUP" -ForegroundColor Green
Write-Host "SQL Server: $SQL_SERVER_NAME.database.windows.net" -ForegroundColor Green
Write-Host "SQL Database: $SQL_DB_NAME" -ForegroundColor Green
Write-Host "SQL Username: $SQL_ADMIN_USER" -ForegroundColor Green
Write-Host ""
Write-Host "=== Next Steps ===" -ForegroundColor Yellow
Write-Host "1. Load the Northwind database:" -ForegroundColor White
Write-Host "   sqlcmd -S $SQL_SERVER_NAME.database.windows.net -d $SQL_DB_NAME -U $SQL_ADMIN_USER -P '$SQL_ADMIN_PASSWORD_PLAIN' -i database\northwind.sql" -ForegroundColor Gray
Write-Host ""
Write-Host "   Or use Azure Data Studio / SQL Server Management Studio" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Your .env file has been updated with the SQL Server details" -ForegroundColor White
Write-Host ""
Write-Host "3. Restart your Flask application (python app.py)" -ForegroundColor White
Write-Host ""
Write-Host "Setup complete!" -ForegroundColor Green
