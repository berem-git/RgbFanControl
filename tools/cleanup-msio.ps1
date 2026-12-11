# Removes MSI's MsIo64.sys driver (service MSIO), left behind by MSI Center. Run elevated.
Start-Transcript -Path (Join-Path $PSScriptRoot 'cleanup-msio.log') -Force | Out-Null
$sys = 'C:\Windows\System32\drivers\MsIo64.sys'
sc.exe stop MSIO
sc.exe delete MSIO
Start-Sleep -Seconds 2
Remove-Item -LiteralPath $sys -Force -ErrorAction SilentlyContinue
if (Test-Path -LiteralPath $sys) {
    # still loaded: Windows deletes it at the next reboot
    Add-Type -Namespace W -Name K -MemberDefinition '[DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool MoveFileEx(string a, string b, int f);'
    "удалится при перезагрузке: $([W.K]::MoveFileEx($sys, $null, 4))"
} else { "файл удалён" }
Stop-Transcript | Out-Null
