# Disables MSI Center background services and autostart. MSI Afterburner is not touched.
# Run as admin. Undo: .\msi-services.ps1 -Undo
param([switch]$Undo)
$ErrorActionPreference = 'Continue'

# Original start modes, used by -Undo. (MSiSCSI and msiserver are Windows services, not MSI's: never listed here.)
$services = [ordered]@{
    LightKeeperService   = 'Automatic'
    Mystic_Light_Service = 'Automatic'
    MSI_Center_Service   = 'Automatic'
    MSI_Case_Service     = 'Automatic'
    MSIREGISTER_MR       = 'Manual'
}
$processes = 'LEDKeeper2', 'LightKeeperService', 'Mystic_Light_Service', 'MSI_Central_Service', 'MSI_Case_Service',
             'MSI.CentralServer', 'MSI.TerminalServer', 'MSI Center', 'MSIRegister', 'MSIRegisterService'
$runKey = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'
$runBackup = Join-Path $PSScriptRoot 'msi-run-backup.txt'

if ($Undo) {
    foreach ($s in $services.Keys) { Set-Service $s -StartupType $services[$s]; "вернул $s -> $($services[$s])" }
    if (Test-Path $runBackup) { New-ItemProperty $runKey -Name MSIRegister -Value (Get-Content $runBackup -Raw).Trim() -Force | Out-Null; "вернул автозапуск MSIRegister" }
    "Готово, перезагрузи ПК."
    return
}

foreach ($s in $services.Keys) {
    if (Get-Service $s -ErrorAction SilentlyContinue) {
        Stop-Service $s -Force -ErrorAction SilentlyContinue
        Set-Service $s -StartupType Disabled
        "отключил службу $s"
    }
}
foreach ($p in $processes) { Get-Process -Name $p -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force; "закрыл процесс $($_.Name)" } }

$v = (Get-ItemProperty $runKey -Name MSIRegister -ErrorAction SilentlyContinue).MSIRegister
if ($v) {
    Set-Content $runBackup $v
    Remove-ItemProperty $runKey -Name MSIRegister
    "убрал автозапуск MSIRegister (бэкап: $runBackup)"
}
Disable-ScheduledTask -TaskName MSI_Toast_Server -ErrorAction SilentlyContinue | Out-Null

"`nОстались (не трогал): MSI Afterburner."
Get-Process | Where-Object { $_.Name -match 'MSI|Mystic|LEDKeeper|Dragon' } | ForEach-Object { "  работает: $($_.Name)" }
