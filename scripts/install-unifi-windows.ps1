# UniFi OS Server 6.0.24 - Windows installer helper
# Run in PowerShell as Administrator:
#   Set-ExecutionPolicy -Scope Process Bypass
#   .\scripts\install-unifi-windows.ps1

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$ServerVersion = '6.0.24'
$WebPort = 11143
$InformPort = 8080
$BaseUrl = 'https://fw-download.ubnt.com/data/unifi-os-server'

function Info($Message) { Write-Host "[+] $Message" -ForegroundColor Green }
function Warn($Message) { Write-Host "[!] $Message" -ForegroundColor Yellow }
function Die($Message)  { Write-Host "[x] $Message" -ForegroundColor Red; exit 1 }

function Test-Listening {
    param([int]$Port)
    return [bool](Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
}

# Pre-flight checks
$Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$Principal = [Security.Principal.WindowsPrincipal]$Identity
if (-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Die 'Run PowerShell as Administrator.'
}
if ([Environment]::OSVersion.Version.Major -lt 10) {
    Die 'Windows 10 or later is required.'
}

$Architecture = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
switch ($Architecture) {
    'X64' {
        $InstallerUrl = "$BaseUrl/e40e-windows-x64-msi-6.0.24-e2935bd7-f760-566c-96e5-d6fdd2b07958.exe"
    }
    'Arm64' {
        $InstallerUrl = "$BaseUrl/499a-windows-arm64-msi-6.0.24-fab4d92b-50c9-56b0-a39f-f1837f3ffa10.exe"
    }
    default {
        Die "Unsupported Windows architecture: $Architecture. Use x64 or ARM64."
    }
}

# If the web interface is already listening, do not download or reinstall.
if (-not (Test-Listening -Port $WebPort)) {
    if (Test-Listening -Port $InformPort) {
        Die "TCP port $InformPort is already in use. Identify the application before continuing."
    }

    $DriveName = $env:SystemDrive.TrimEnd(':')
    $FreeSpaceGB = [math]::Floor((Get-PSDrive -Name $DriveName).Free / 1GB)
    if ($FreeSpaceGB -lt 20) {
        Die "At least 20 GB free space is recommended on $env:SystemDrive. Found $FreeSpaceGB GB."
    }

    $InstallerPath = Join-Path $env:TEMP "unifi-os-server-$ServerVersion.exe"
    Info "Downloading UniFi OS Server $ServerVersion for $Architecture..."
    & curl.exe --fail --location --silent --show-error --output $InstallerPath $InstallerUrl
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $InstallerPath)) {
        Die 'Download failed. Check connectivity and the official Ubiquiti download page.'
    }

    $Signature = Get-AuthenticodeSignature -FilePath $InstallerPath
    if ($Signature.Status -ne 'Valid') {
        Remove-Item $InstallerPath -Force -ErrorAction SilentlyContinue
        Die "Installer Authenticode signature is not valid: $($Signature.Status)"
    }

    $Signer = $Signature.SignerCertificate.Subject
    Info "Authenticode signature is valid. Signer: $Signer"
    if ($Signer -notmatch 'Ubiquiti|UBNT') {
        Die 'The executable is signed, but the signer does not appear to be Ubiquiti. Do not run it until independently verified.'
    }

    Info 'Launching the installer. Follow the setup wizard.'
    Info 'If the installer requests a reboot, reboot and run this helper again.'
    Start-Process -FilePath $InstallerPath -Wait
}
else {
    Info "TCP $WebPort is already listening; skipping installer download."
}

# Windows Defender Firewall rules
Info 'Configuring inbound Windows Firewall rules (Domain and Private profiles)...'
Get-NetFirewallRule -DisplayName 'UniFi OS Server - *' -ErrorAction SilentlyContinue |
    Remove-NetFirewallRule

# Core access: local console, device inform, STUN and layer-2 discovery.
New-NetFirewallRule -DisplayName 'UniFi OS Server - Core TCP' -Direction Inbound -Action Allow -Protocol TCP -Profile Domain,Private -LocalPort $WebPort,$InformPort | Out-Null
New-NetFirewallRule -DisplayName 'UniFi OS Server - Core UDP' -Direction Inbound -Action Allow -Protocol UDP -Profile Domain,Private -LocalPort 3478,10001 | Out-Null

# Optional application features. Keep these rules only if the client uses them.
New-NetFirewallRule -DisplayName 'UniFi OS Server - Optional TCP' -Direction Inbound -Action Allow -Protocol TCP -Profile Domain,Private -LocalPort 6789,8444,8880-8882 | Out-Null
New-NetFirewallRule -DisplayName 'UniFi OS Server - Optional UDP' -Direction Inbound -Action Allow -Protocol UDP -Profile Domain,Private -LocalPort 5514 | Out-Null

# Report
Info 'Checking the local web interface...'
$WebStatus = 'not responding yet'
for ($Attempt = 0; $Attempt -lt 90; $Attempt++) {
    if (Test-Listening -Port $WebPort) {
        $WebStatus = 'listening'
        break
    }
    Start-Sleep -Seconds 5
}

$Config = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.IPv4Address } |
    Select-Object -First 1

$ServerIP = $null
$InterfaceAlias = 'unknown'
if ($Config) {
    $ServerIP = $Config.IPv4Address |
        Where-Object { $_.IPAddress -notlike '169.254.*' } |
        Select-Object -First 1 -ExpandProperty IPAddress
    $InterfaceAlias = $Config.InterfaceAlias
}

Write-Host ''
Write-Host '========== UniFi OS Server =========='
if ($ServerIP) {
    Write-Host " Web interface : https://$($ServerIP):$WebPort" -ForegroundColor Green
    Write-Host " Inform URL    : http://$($ServerIP):$InformPort/inform"
    Write-Host " Host / IP     : $env:COMPUTERNAME / $ServerIP ($InterfaceAlias)"
}
else {
    Warn 'Could not determine the server IPv4 address. Check the active network adapter.'
}
Write-Host " Web UI status : $WebStatus"
Write-Host ''
Write-Host 'Next: complete the setup wizard, reserve the server IP in DHCP, and test adoption.'
Write-Host 'For devices on other VLANs, review docs/firewall-and-ports.md.'
Write-Host 'UniFi OS Server is not a Windows Service; keep the host and application running.'
