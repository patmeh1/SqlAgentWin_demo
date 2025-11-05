# Azure SQL Database Setup Script with Azure AD Authentication
# Creates Azure SQL Server with Azure AD-only authentication (required by policy)

# Configuration
$RESOURCE_GROUP = "NYP_sql_agent"
$LOCATION = "eastus2"
$TIMESTAMP = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$SQL_SERVER_NAME = "nyp-sql-$TIMESTAMP"
$SQL_DB_NAME = "Northwind"

Write-Host "=== Azure SQL Database Setup (Azure AD Auth) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Configuration:" -ForegroundColor Yellow
Write-Host "  Resource Group: $RESOURCE_GROUP"
Write-Host "  Location: $LOCATION"
Write-Host "  SQL Server: $SQL_SERVER_NAME"
Write-Host "  Database: $SQL_DB_NAME"
Write-Host "  Authentication: Azure AD Only (required by policy)"
Write-Host ""

# Check Azure CLI
try {
    az --version | Out-Null
} catch {
    Write-Host "❌ Azure CLI not installed" -ForegroundColor Red
    exit 1
}

# Check login
Write-Host "Checking Azure login..." -ForegroundColor Cyan
az account show 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Not logged in. Logging in..." -ForegroundColor Yellow
    az login
}

$SUBSCRIPTION_ID = az account show --query id -o tsv
$USER_OBJECT_ID = az ad signed-in-user show --query id -o tsv
$USER_EMAIL = az ad signed-in-user show --query userPrincipalName -o tsv

Write-Host "✅ Using subscription: $SUBSCRIPTION_ID" -ForegroundColor Green
Write-Host "✅ Current user: $USER_EMAIL" -ForegroundColor Green
Write-Host "✅ User Object ID: $USER_OBJECT_ID" -ForegroundColor Green
Write-Host ""

# Create or check resource group
$rgExists = az group exists --name $RESOURCE_GROUP
if ($rgExists -eq "false") {
    Write-Host "Creating resource group..." -ForegroundColor Cyan
    az group create --name $RESOURCE_GROUP --location $LOCATION --output table
} else {
    Write-Host "✅ Resource group exists" -ForegroundColor Green
}

# Create SQL Server with Azure AD admin
Write-Host ""
Write-Host "Creating SQL Server with Azure AD authentication..." -ForegroundColor Cyan
Write-Host "(This may take a few minutes)" -ForegroundColor Gray

az sql server create `
    --name $SQL_SERVER_NAME `
    --resource-group $RESOURCE_GROUP `
    --location $LOCATION `
    --enable-ad-only-auth `
    --external-admin-principal-type User `
    --external-admin-name $USER_EMAIL `
    --external-admin-sid $USER_OBJECT_ID `
    --output table

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to create SQL Server" -ForegroundColor Red
    Write-Host ""
    Write-Host "Common issues:" -ForegroundColor Yellow
    Write-Host "  - Name already taken (try again, timestamp will be different)" -ForegroundColor White
    Write-Host "  - Insufficient permissions" -ForegroundColor White
    Write-Host "  - Policy restrictions" -ForegroundColor White
    exit 1
}

Write-Host "✅ SQL Server created with Azure AD authentication" -ForegroundColor Green

# Configure firewall
Write-Host ""
Write-Host "Configuring firewall rules..." -ForegroundColor Cyan

# Allow Azure services
az sql server firewall-rule create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name "AllowAzureServices" `
    --start-ip-address 0.0.0.0 `
    --end-ip-address 0.0.0.0 `
    --output none

Write-Host "✅ Azure services allowed" -ForegroundColor Green

# Get and add client IP
$CLIENT_IP = (Invoke-WebRequest -Uri "https://api.ipify.org" -UseBasicParsing).Content.Trim()
Write-Host "Your IP: $CLIENT_IP" -ForegroundColor Yellow

az sql server firewall-rule create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name "ClientIP" `
    --start-ip-address $CLIENT_IP `
    --end-ip-address $CLIENT_IP `
    --output none

Write-Host "✅ Client IP added to firewall" -ForegroundColor Green

# Create database
Write-Host ""
Write-Host "Creating database..." -ForegroundColor Cyan
az sql db create `
    --resource-group $RESOURCE_GROUP `
    --server $SQL_SERVER_NAME `
    --name $SQL_DB_NAME `
    --service-objective Basic `
    --backup-storage-redundancy Local `
    --output table

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to create database" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Database created" -ForegroundColor Green

# Update .env file
Write-Host ""
Write-Host "Updating .env file..." -ForegroundColor Cyan

$envPath = Join-Path (Split-Path $PSScriptRoot -Parent) ".env"
$envContent = Get-Content $envPath -Raw

$envContent = $envContent -replace 'SQL_SERVER=.*', "SQL_SERVER=$SQL_SERVER_NAME.database.windows.net"
$envContent = $envContent -replace 'SQL_AUTH_TYPE=.*', "SQL_AUTH_TYPE=azure_ad"

$envContent | Set-Content $envPath -NoNewline

Write-Host "✅ .env file updated" -ForegroundColor Green

# Summary
Write-Host ""
Write-Host "=== Setup Complete ===" -ForegroundColor Green
Write-Host ""
Write-Host "📋 Connection Details:" -ForegroundColor Cyan
Write-Host "  Server: $SQL_SERVER_NAME.database.windows.net" -ForegroundColor White
Write-Host "  Database: $SQL_DB_NAME" -ForegroundColor White
Write-Host "  Authentication: Azure AD (using your Azure CLI login)" -ForegroundColor White
Write-Host "  Admin: $USER_EMAIL" -ForegroundColor White
Write-Host ""
Write-Host "📝 Next Steps:" -ForegroundColor Yellow
Write-Host "  1. Load Northwind data:" -ForegroundColor White
Write-Host "     sqlcmd -S $SQL_SERVER_NAME.database.windows.net -d $SQL_DB_NAME -G -i database\northwind.sql" -ForegroundColor Gray
Write-Host "     (The -G flag uses Azure AD authentication)" -ForegroundColor Gray
Write-Host ""
Write-Host "  2. Test connection:" -ForegroundColor White
Write-Host "     python test_sql_connection.py" -ForegroundColor Gray
Write-Host ""
Write-Host "  3. Start application:" -ForegroundColor White
Write-Host "     python app.py" -ForegroundColor Gray
Write-Host ""
Write-Host "Note: Your application will use Azure AD authentication automatically" -ForegroundColor Cyan
Write-Host "Make sure you are logged in with az login before running the app" -ForegroundColor Cyan
Write-Host ""
