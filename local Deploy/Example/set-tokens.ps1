# Run the Python script and capture output
$output = python3 get_access_token.py 2>&1 | Out-String

# Extract tokens using regex (tokens are between quotes after the environment variable names)
if ($output -match '\$env:ENTITLEMENT_TOKEN = "([^"]+)"') {
    $env:ENTITLEMENT_TOKEN = $matches[1]
    Write-Host "✅ ENTITLEMENT_TOKEN set" -ForegroundColor Green
} else {
    Write-Host "❌ Failed to extract ENTITLEMENT_TOKEN" -ForegroundColor Red
    exit 1
}

if ($output -match '\$env:GROUP_USER_TOKEN = "([^"]+)"') {
    $env:GROUP_USER_TOKEN = $matches[1]
    Write-Host "✅ GROUP_USER_TOKEN set" -ForegroundColor Green
} else {
    Write-Host "❌ Failed to extract GROUP_USER_TOKEN" -ForegroundColor Red
    exit 1
}

Write-Host "`n🚀 Environment variables set! You can now run:" -ForegroundColor Cyan
Write-Host "   bicep local-deploy main.bicepparam" -ForegroundColor Yellow
