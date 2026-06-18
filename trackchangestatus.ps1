# ------------------------------------------------------------
# Export Dataverse Entities With Change Tracking Enabled
# Uses Dataverse Web API (works even when PAC CLI does not)
# Output: tracked_entities.csv
# ------------------------------------------------------------

# Set your environment URL (no trailing slash)
$envUrl = "https://hemy-dev.crm4.dynamics.com"

$csvPath = "tracked_entities.csv"

try {
    # ---------------------------
    # Acquire OAuth token
    # ---------------------------
    $token = az account get-access-token `
        --resource "$envUrl" `
        --query accessToken `
        -o tsv 2>$null

    if (-not $token) {
        Write-Host "Authentication failed. Login using: az login"
        exit 1
    }

    # ---------------------------
    # Query Dataverse metadata
    # ---------------------------
    $queryUrl = "$envUrl/api/data/v9.2/EntityDefinitions?" +
                "`$select=LogicalName,DisplayName,ChangeTrackingEnabled"

    $headers = @{ 
        Authorization = "Bearer $token"
        Accept = "application/json"
        "OData-Version" = "4.0"
    }

    $response = Invoke-RestMethod -Uri $queryUrl -Headers $headers -Method Get

    if (-not $response.value) {
        Write-Host "No entity metadata returned."
        exit 1
    }

    # ---------------------------
    # Filter for Change Tracking
    # ---------------------------
    $tracked = $response.value | 
        Where-Object { $_.ChangeTrackingEnabled -eq $true } |
        Select-Object DisplayName, LogicalName, ChangeTrackingEnabled

    if ($tracked.Count -eq 0) {
        Write-Host "No entities with Change Tracking enabled."
        exit 0
    }

    # ---------------------------
    # Export to CSV
    # ---------------------------
    $tracked | Export-Csv -Path $csvPath -NoTypeInformation

    Write-Host "Done. Export saved: $csvPath"
}
catch {
    Write-Host "Unexpected error: $($_.Exception.Message)"
    exit 1
}
