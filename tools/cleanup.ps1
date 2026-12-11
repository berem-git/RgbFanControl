# Removes MSI Center (+ SDK, MSIRegister, Toast Server) and Thermalright TRCC. Run elevated.
# Never touches MSI Afterburner or RivaTuner (E:\MSI Afterburner, E:\RivaTuner Statistics Server) or Windows' own MSiSCSI / msiserver.
$ErrorActionPreference = 'Continue'
Start-Transcript -Path (Join-Path $PSScriptRoot 'cleanup.log') -Force | Out-Null

$keep = 'Afterburner|RivaTuner|RTSS'
$dirs = 'C:\Program Files (x86)\MSI', 'C:\ProgramData\MSI', 'C:\TRCCCAP', 'D:\TRCCCAP', 'D:\thermalright'

"== процессы"
Get-Process | Where-Object { $_.Path -and $_.Path -notmatch $keep -and ($_.Path -like 'C:\Program Files (x86)\MSI\*' -or $_.Path -like 'D:\TRCCCAP\*' -or $_.Path -like 'C:\TRCCCAP\*') } |
    ForEach-Object { "стоп $($_.Name)"; Stop-Process -Id $_.Id -Force }

"== MSI Center из Store"
Get-AppxPackage -AllUsers -Name '9426MICRO-STARINTERNATION.MSICenter' | ForEach-Object { "удаляю $($_.PackageFullName)"; Remove-AppxPackage -Package $_.PackageFullName -AllUsers }
Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq '9426MICRO-STARINTERNATION.MSICenter' | ForEach-Object { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName | Out-Null }

"== деинсталляторы"
foreach ($u in 'C:\Program Files (x86)\MSI\MSI Center\unins000.exe', 'C:\Program Files (x86)\MSI\MSIRegister\unins000.exe') {
    if (Test-Path $u) { "запускаю $u"; Start-Process $u -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait }
}
if (Test-Path 'D:\TRCCCAP\TRCCCAP.Uninstall.exe') { "запускаю деинсталлятор TRCC"; Start-Process 'D:\TRCCCAP\TRCCCAP.Uninstall.exe' -ArgumentList '/uninstall' -Wait }

"== службы"
foreach ($s in 'LightKeeperService', 'Mystic_Light_Service', 'MSI_Center_Service', 'MSI_Case_Service', 'MSIREGISTER_MR') {
    if (Get-Service $s -ErrorAction SilentlyContinue) { "удаляю службу $s"; Stop-Service $s -Force -ErrorAction SilentlyContinue; sc.exe delete $s | Out-Null }
}

"== задания"
if (Get-ScheduledTask -TaskName 'MSI_Toast_Server' -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName 'MSI_Toast_Server' -Confirm:$false; "удалено MSI_Toast_Server" }

"== записи в «Установка и удаление»"
foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{15289038-41BE-48F8-B8B9-0B1021D3089E}}_is1',
               'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{80B995A4-3A86-4690-98A6-563F1A788835}_is1',
               'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\TRCCCAP', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\TRCCCAP',
               'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\TRCCCAP') {
    if (Test-Path -LiteralPath $k) { Remove-Item -LiteralPath $k -Recurse -Force; "убрал $k" }
}

"== ярлыки"
$lnkRoots = "$env:PUBLIC\Desktop", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:USERPROFILE\Desktop", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"
Get-ChildItem $lnkRoots -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'TRCC|MSI Center|MSIRegister' -and $_.Name -notmatch $keep } |
    ForEach-Object { "ярлык $($_.FullName)"; Remove-Item -LiteralPath $_.FullName -Force }

"== папки"
foreach ($d in $dirs) {
    if ($d -match $keep) { throw "защита: $d" }
    if (Test-Path -LiteralPath $d) { "удаляю $d"; Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction Continue }
}

"== проверка"
foreach ($d in $dirs) { if (Test-Path -LiteralPath $d) { "ОСТАЛОСЬ (занято?): $d" } }
foreach ($k in 'E:\MSI Afterburner\MSIAfterburner.exe', 'E:\RivaTuner Statistics Server') { "{0}: {1}" -f $k, $(if (Test-Path $k) { 'на месте' } else { 'НЕТ!' }) }
"готово"
Stop-Transcript | Out-Null
