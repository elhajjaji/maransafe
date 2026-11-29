# SPDX-FileCopyrightText: 2026 AbdERRAHMAN EL HAJJAJI
# SPDX-License-Identifier: Apache-2.0
# MaranSafe - brings the Hyper-V VM back up from the configuration file, without reinstalling anything:
#   1. VM missing from Hyper-V        -> registered again from its files (copied to MARANSAFE_VM_DIR if needed)
#   2. VM stored somewhere else       -> moved to MARANSAFE_VM_DIR
#   3. first-boot disk (seed.iso) not found -> ejected
#   4. network adapter disconnected   -> connected to the MARANSAFE_VM_SWITCH switch
#   5. VM stopped                     -> started, then waits for its IP address
#   6. IP address changed             -> MARANSAFE_VM_IP updated in the configuration file
#   7. checks the dashboard (8080), SSH (22) and Remote Desktop (3389)
# Safe to run again at any time: whatever is already right is left untouched.
#
#   powershell -ExecutionPolicy Bypass -File deploy\vm-windows\demarrer_vm.ps1
#   powershell -ExecutionPolicy Bypass -File deploy\vm-windows\demarrer_vm.ps1 -Verifier    (changes nothing, says what would be done)
#   powershell -ExecutionPolicy Bypass -File deploy\vm-windows\demarrer_vm.ps1 -Config C:\other\config.env
#
# Configuration file: deploy\vm-common\config.env (else vm\config.env), the same one installer_controle.sh uses.
#   MARANSAFE_VM_NAME=bureau-enfants        VM name in Hyper-V
#   MARANSAFE_VM_IP=192.168.1.50            expected address (corrected by this script if it changed)
#   MARANSAFE_PORT=8080                     dashboard port
#   MARANSAFE_VM_DIR=C:/vm/maransafe        folder where the VM must be stored (forward slashes /, not \)
#   MARANSAFE_VM_SWITCH=Externe-WiFi        Hyper-V network switch
#   MARANSAFE_VM_SOURCE=C:/vm/old           where to look for the files of an unregistered VM (default: the project's vm folder)
param(
    [string]$Config = '',
    [switch]$Verifier
)
$ErrorActionPreference = 'Stop'
$Racine = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

# --- administrator rights: the script relaunches itself in an administrator window
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Write-Host "Administrator rights required: opening an administrator window..." -ForegroundColor Yellow
    $a = @('-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($Config)   { $a += @('-Config', "`"$Config`"") }
    if ($Verifier) { $a += '-Verifier' }
    Start-Process powershell -Verb RunAs -ArgumentList $a
    return
}
if (-not (Get-Command Get-VM -ErrorAction SilentlyContinue)) { throw "Hyper-V is not installed on this computer (see creer_vm.ps1)." }

# --- configuration file
if (-not $Config) {
    $Config = Join-Path $Racine 'deploy\vm-common\config.env'
    if (-not (Test-Path $Config)) { $Config = Join-Path $Racine 'vm\config.env' }
}
if (-not (Test-Path $Config)) { throw "Configuration file not found: $Config (copy deploy\vm-common\config.env.example)." }
$conf = @{}
foreach ($l in [IO.File]::ReadAllLines($Config)) {
    if ($l -match '^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$') { $conf[$Matches[1]] = $Matches[2].Trim('"').Trim("'") }
}
function Lire($cle, $defaut) { if ($conf.ContainsKey($cle) -and $conf[$cle]) { return $conf[$cle] } return $defaut }
$Nom    = Lire 'MARANSAFE_VM_NAME'   'bureau-enfants'
$IpConf = Lire 'MARANSAFE_VM_IP'     ''
$Port   = [int](Lire 'MARANSAFE_PORT' '8080')
$Switch = Lire 'MARANSAFE_VM_SWITCH' 'Externe-WiFi'
$Source = (Lire 'MARANSAFE_VM_SOURCE' (Join-Path $Racine 'vm')).Replace('/', '\').TrimEnd('\')
$Dir    = (Lire 'MARANSAFE_VM_DIR'    $Source).Replace('/', '\').TrimEnd('\')

Write-Host "Configuration: $Config"
Write-Host "  VM '$Nom' - target folder: $Dir - switch: $Switch - expected address: $IpConf"
if ($Verifier) { Write-Host "  Check mode: nothing will be changed." -ForegroundColor Yellow }
$script:n = 0
function Etape($texte) { $script:n++; Write-Host ""; Write-Host "[$script:n] $texte" -ForegroundColor Cyan }
function Faire($texte, [scriptblock]$action) {
    if ($Verifier) { Write-Host "    TO DO: $texte" -ForegroundColor Yellow; return $false }
    Write-Host "    $texte..."
    & $action
    return $true
}
function Sous($chemin, $dossier) { return ([string]$chemin).ToLower().StartsWith($dossier.ToLower() + '\') -or ([string]$chemin).ToLower() -eq $dossier.ToLower() }

# --- 1. VM registered in Hyper-V?
Etape "VM registered in Hyper-V"
$vm = Get-VM -Name $Nom -ErrorAction SilentlyContinue
if ($vm) {
    Write-Host "    OK: $($vm.Path) (state: $($vm.State))"
} else {
    # VM configuration file (.vmcx): first in the target folder, otherwise in the source folder
    $vmcx = $null
    foreach ($d in @($Dir, $Source)) {
        if (-not $vmcx -and (Test-Path $d)) {
            $vmcx = Get-ChildItem $d -Recurse -Filter *.vmcx -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($vmcx) { $ou = $d }
        }
    }
    if (-not $vmcx) { throw "VM '$Nom' is missing from Hyper-V and no .vmcx file was found in $Dir or in $Source. For a new VM: creer_vm.ps1." }
    Write-Host "    VM missing from Hyper-V. Files found: $($vmcx.FullName)"
    $p = @{ Path = $vmcx.FullName }
    $copie = ($ou -ne $Dir)
    if ($copie) {
        $p.Copy = $true
        $p.VirtualMachinePath = Join-Path $Dir "hyperv\$Nom"
        $disques = @(Get-ChildItem $Source -Filter *.vhdx -ErrorAction SilentlyContinue)
        $dejaLa  = @($disques | Where-Object { Test-Path (Join-Path $Dir $_.Name) })
        if ($disques.Count -and -not $dejaLa.Count) {          # disk still has to be copied to the target folder
            $p.VhdSourcePath = $Source
            $p.VhdDestinationPath = $Dir
        }
    }
    $texte = if ($copie) { "Registering the VM again, copying it to $Dir (the disk can take several minutes)" } else { "Registering the VM again in place" }
    $fait = Faire $texte {
        if (-not (Test-Path $Dir)) { New-Item -ItemType Directory -Force $Dir | Out-Null }
        $r = Compare-VM @p
        foreach ($i in @($r.Incompatibilities)) {
            if ($i.Source -is [Microsoft.HyperV.PowerShell.HardDiskDrive]) {            # disk expected in the wrong place
                $nomDisque = Split-Path $i.Source.Path -Leaf
                $trouve = @($Dir, $Source) | ForEach-Object { Join-Path $_ $nomDisque } | Where-Object { Test-Path $_ } | Select-Object -First 1
                if (-not $trouve) { throw "Disk $nomDisque not found in $Dir or in $Source." }
                Write-Host "      disk: $trouve"
                Set-VMHardDiskDrive -VMHardDiskDrive $i.Source -Path $trouve
            } elseif ($i.Source -is [Microsoft.HyperV.PowerShell.VMNetworkAdapter]) {  # unknown switch: reconnected below
                Disconnect-VMNetworkAdapter -VMNetworkAdapter $i.Source
            } elseif ($i.Source -is [Microsoft.HyperV.PowerShell.DvdDrive]) {           # first-boot disk missing
                Set-VMDvdDrive -VMDvdDrive $i.Source -Path $null
            } else {
                Write-Host "      note from Hyper-V: $($i.Message)" -ForegroundColor Yellow
            }
        }
        Import-VM -CompatibilityReport $r | Out-Null
    }
    if (-not $fait) { Write-Host ""; Write-Host "Check finished: run again without -Verifier to apply." -ForegroundColor Yellow; return }
    $vm = Get-VM -Name $Nom
    Write-Host "    OK: $($vm.Path)"
}

# --- 2. VM stored in the right place?
Etape "VM location"
$chemins = @($vm.Path) + @(Get-VMHardDiskDrive -VMName $Nom | ForEach-Object { $_.Path })
$ailleurs = @($chemins | Where-Object { $_ -and -not (Sous $_ $Dir) })
if ($ailleurs.Count) {
    Write-Host "    Outside $Dir : $($ailleurs -join ' ; ')"
    Faire "Moving the VM to $Dir (several minutes)" { Move-VMStorage -VMName $Nom -DestinationStoragePath $Dir } | Out-Null
} else {
    Write-Host "    OK: everything is under $Dir"
}

# --- 3. first-boot disk not found
Etape "Virtual DVD drive"
$dvd = @(Get-VMDvdDrive -VMName $Nom | Where-Object { $_.Path -and -not (Test-Path $_.Path) })
if ($dvd.Count) {
    foreach ($d in $dvd) { Faire "Ejecting $($d.Path) (not found, only needed for the first boot)" { Set-VMDvdDrive -VMDvdDrive $d -Path $null } | Out-Null }
} else {
    Write-Host "    OK"
}

# --- 4. network
Etape "Network"
$carte = Get-VMNetworkAdapter -VMName $Nom | Select-Object -First 1
if ($carte.SwitchName) {
    Write-Host "    OK: switch '$($carte.SwitchName)'"
} elseif (Get-VMSwitch -Name $Switch -ErrorAction SilentlyContinue) {
    Faire "Connecting to switch '$Switch'" { Connect-VMNetworkAdapter -VMName $Nom -SwitchName $Switch } | Out-Null
} else {
    throw "Network adapter disconnected and switch '$Switch' not found. Existing switches: $((Get-VMSwitch).Name -join ', ')."
}

# --- 5. start and IP address
Etape "Start"
$vm = Get-VM -Name $Nom
if ($vm.State -ne 'Running') {
    $fait = Faire "Starting the VM" { Start-VM -Name $Nom }
    if (-not $fait) { Write-Host ""; Write-Host "Check finished: run again without -Verifier to apply." -ForegroundColor Yellow; return }
} else {
    Write-Host "    OK: already running"
}
Write-Host "    Waiting for the IP address (up to 5 min)..."
$ip = $null
for ($i = 0; $i -lt 60 -and -not $ip; $i++) {
    $ip = (Get-VMNetworkAdapter -VMName $Nom).IPAddresses | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' -and $_ -notlike '169.254*' } | Select-Object -First 1
    if (-not $ip) { Start-Sleep 5 }
}
if (-not $ip) { throw "No IP address obtained. Open the VM console in Hyper-V Manager to see what is happening." }
$mac = ((Get-VMNetworkAdapter -VMName $Nom | Select-Object -First 1).MacAddress -replace '(..)(?!$)', '$1:')
Write-Host "    VM address: $ip   (MAC $mac)" -ForegroundColor Green

# --- 6. address in the configuration file
Etape "Address in the configuration file"
if ($ip -eq $IpConf) {
    Write-Host "    OK: MARANSAFE_VM_IP=$IpConf"
} else {
    Write-Host "    The file says '$IpConf', the VM has '$ip'."
    Faire "Updating MARANSAFE_VM_IP (previous version kept in $(Split-Path $Config -Leaf).avant)" {
        $texte = [IO.File]::ReadAllText($Config)
        [IO.File]::WriteAllText("$Config.avant", $texte, (New-Object Text.UTF8Encoding($false)))
        if ($texte -match '(?m)^MARANSAFE_VM_IP=.*$') {
            $texte = [regex]::Replace($texte, '(?m)^MARANSAFE_VM_IP=[^\r\n]*', "MARANSAFE_VM_IP=$ip")
        } else {
            $texte = $texte.TrimEnd("`r", "`n") + "`nMARANSAFE_VM_IP=$ip`n"
        }
        [IO.File]::WriteAllText($Config, $texte, (New-Object Text.UTF8Encoding($false)))      # no BOM: bash reads this file too
    } | Out-Null
    Write-Host "    Tip: in your internet router, reserve address $ip for MAC address $mac."
}

# --- 7. services
Etape "MaranSafe services"
function Ouvert($hote, $port) {
    $c = New-Object Net.Sockets.TcpClient
    try { return $c.ConnectAsync($hote, $port).Wait(3000) -and $c.Connected } catch { return $false } finally { $c.Close() }
}
$etat = [ordered]@{}
foreach ($s in @(@('Parents dashboard', $Port), @('SSH', 22), @('Remote Desktop', 3389))) {
    $ok = $false
    for ($i = 0; $i -lt 12 -and -not $ok; $i++) { $ok = Ouvert $ip $s[1]; if (-not $ok) { Start-Sleep 5 } }
    $etat[$s[0]] = $ok
    $couleur = if ($ok) { 'Green' } else { 'Red' }
    $mot = if ($ok) { 'answers' } else { 'does not answer' }
    Write-Host ("    {0,-20} port {1,-5} {2}" -f $s[0], $s[1], $mot) -ForegroundColor $couleur
}

Write-Host ""
if ($etat['Parents dashboard'] -and $etat['Remote Desktop']) {
    Write-Host "READY. Parents: https://${ip}:$Port   -   Kids: Remote Desktop on $ip" -ForegroundColor Green
} elseif ($etat['SSH']) {
    Write-Host "The VM is running but MaranSafe is not complete. In Git Bash, from the project folder:" -ForegroundColor Yellow
    Write-Host "    bash deploy/vm-common/installer_controle.sh"
} else {
    Write-Host "The VM has an address but does not answer yet. Run this script again in a few minutes, or see diag_vm.ps1." -ForegroundColor Yellow
}
