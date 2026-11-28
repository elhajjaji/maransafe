# SPDX-FileCopyrightText: 2026 AbdERRAHMAN EL HAJJAJI
# SPDX-License-Identifier: Apache-2.0
# MaranSafe - installe l'envoi de la charge de ce PC au tableau de bord (indicateur « PC » de l'en-tete).
# Tache planifiee de l'utilisateur courant, lancee a l'ouverture de session, sans fenetre. Pas besoin d'etre administrateur.
# Usage : powershell -ExecutionPolicy Bypass -File deploy\vm-windows\installer_charge_hote.ps1
# Desinstaller : Unregister-ScheduledTask -TaskName 'MaranSafe charge' -Confirm:$false
$script = Join-Path $PSScriptRoot 'charge_hote.ps1'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`""
$declencheur = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$reglages = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'MaranSafe charge' -Action $action -Trigger $declencheur -Settings $reglages -Description 'MaranSafe : charge de ce PC pour le tableau de bord' -Force | Out-Null
Start-ScheduledTask -TaskName 'MaranSafe charge'
"Tache « MaranSafe charge » installee et demarree."
