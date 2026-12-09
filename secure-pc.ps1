# secure-pc.ps1 - Securisation dyal PC Windows (SMB / ports 135,139,445)
# Lancer b PowerShell "Run as Administrator"

# Ila bghiti tfi partage fichiers/imprimantes, bddl hadi l $true
$DisableFileSharing = $false

# --- 0. Verification admin ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[!] Khassk tlanci PowerShell b Administrator." -ForegroundColor Red
    exit 1
}

# --- 1. Pare-feu mfa3l 3la kol les profils ---
Write-Host "[1] Activation dyal Pare-feu..." -ForegroundColor Cyan
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True

# --- 2. Reseau f mode Prive ---
Write-Host "[2] Reseau 3la 'Prive'..." -ForegroundColor Cyan
Get-NetConnectionProfile | ForEach-Object {
    Set-NetConnectionProfile -InterfaceIndex $_.InterfaceIndex -NetworkCategory Private
}

# --- 3. Desactivation SMBv1 ---
Write-Host "[3] Desactivation dyal SMBv1..." -ForegroundColor Cyan
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction SilentlyContinue | Out-Null

# --- 4. Blocage dyal 135/139/445 mn Internet ---
Write-Host "[4] Blocage dyal ports 135,139,445 mn Internet..." -ForegroundColor Cyan
Remove-NetFirewallRule -DisplayName "Block-SMB-RPC-Internet" -ErrorAction SilentlyContinue
New-NetFirewallRule -DisplayName "Block-SMB-RPC-Internet" `
    -Direction Inbound -Action Block -Protocol TCP `
    -LocalPort 135,139,445 -RemoteAddress Internet `
    -Profile Any | Out-Null

# --- 5. (Optionnel) Desactivation partage fichiers/imprimantes ---
if ($DisableFileSharing) {
    Write-Host "[5] Desactivation dyal partage fichiers/imprimantes..." -ForegroundColor Cyan
    Get-NetFirewallRule -DisplayGroup "File and Printer Sharing" -ErrorAction SilentlyContinue |
        Disable-NetFirewallRule
    Get-NetFirewallRule -DisplayGroup "Partage de fichiers et d'imprimantes" -ErrorAction SilentlyContinue |
        Disable-NetFirewallRule
} else {
    Write-Host "[5] Partage fichiers/imprimantes: ma tbddelch." -ForegroundColor Yellow
}

# --- 6. Lancement dyal Windows Update ---
Write-Host "[6] Lancement dyal scan Windows Update..." -ForegroundColor Cyan
Start-Process "usoclient.exe" -ArgumentList "StartScan" -ErrorAction SilentlyContinue
Start-Process "ms-settings:windowsupdate"

# --- Resume ---
Write-Host "`n=== Resume ===" -ForegroundColor Green
Write-Host ("SMBv1 mfa3l      : " + (Get-SmbServerConfiguration).EnableSMB1Protocol)
Get-NetFirewallProfile | Select-Object Name, Enabled | Format-Table -AutoSize
Get-NetConnectionProfile | Select-Object Name, NetworkCategory | Format-Table -AutoSize
Write-Host "Redemarri PC mn be3d bach kolchi yt'applica." -ForegroundColor Green
