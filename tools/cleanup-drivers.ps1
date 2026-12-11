# Unloads and removes MSI Center's leftover NTIOLib kernel drivers, then the empty MSI folder. Run elevated.
Start-Transcript -Path (Join-Path $PSScriptRoot 'cleanup-drivers.log') -Force | Out-Null
$dir = 'C:\Program Files (x86)\MSI'
foreach ($s in 'NTIOLib_MysticLight', 'NTIOLib_CC_COMM') {
    sc.exe stop $s
    sc.exe delete $s
}
Start-Sleep -Seconds 2
Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
if (Test-Path -LiteralPath $dir) {
    # still loaded: let Windows delete the files at the next reboot
    Add-Type -Namespace W -Name K -MemberDefinition '[DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool MoveFileEx(string a, string b, int f);'
    Get-ChildItem -LiteralPath $dir -Recurse -File | ForEach-Object { "при перезагрузке: $($_.FullName) -> $([W.K]::MoveFileEx($_.FullName, $null, 4))" }
    Get-ChildItem -LiteralPath $dir -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending | ForEach-Object { [void][W.K]::MoveFileEx($_.FullName, $null, 4) }
    [void][W.K]::MoveFileEx($dir, $null, 4)
} else { "папка удалена" }
Stop-Transcript | Out-Null
