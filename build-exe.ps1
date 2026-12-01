# Builds megiphone-backup.exe (single file) on Windows. Run via BUILD-EXE.cmd.
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$main = [IO.File]::ReadAllText((Join-Path $here 'megiphone-backup.ps1'))
$gui  = [IO.File]::ReadAllText((Join-Path $here 'megiphone-web.ps1'))
$marker = 'if ($Web) { . (Join-Path $PSScriptRoot "megiphone-web.ps1") } else { . (Join-Path $PSScriptRoot "megiphone-gui.ps1") }'
if (-not $main.Contains($marker)) { throw 'Unexpected megiphone-backup.ps1 layout.' }
$app = $main.Replace($marker, $gui)
# the exe opens the web page by default when started without command-line jobs
$app = $app.Replace("`$script:Version = '2.0.0'", "`$script:Version = '2.0.0'`r`nif (-not `$NoGui -and `$Restore -eq '' -and `$Schedule -eq '') { `$Web = [switch]::Present }")
$tmp = Join-Path $env:TEMP 'megiphone-app.ps1'
[IO.File]::WriteAllText($tmp, $app, (New-Object Text.UTF8Encoding($true)))
if (-not (Get-Module -ListAvailable ps2exe)) {
  Write-Host 'Installing the ps2exe builder (one time, from the PowerShell Gallery)...'
  Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
  Install-Module ps2exe -Scope CurrentUser -Force
}
Import-Module ps2exe
$out = Join-Path $here 'megiphone-backup.exe'
Invoke-ps2exe -inputFile $tmp -outputFile $out -noConsole -STA -title 'megiphone-backup' -description 'Copy iPhone photos and videos to a Windows PC' -version '2.0.0.0' -product 'megiphone-backup' -copyright '2026 Marwan Megahy'
if (Test-Path $out) { Write-Host "Done: $out" } else { throw 'Build failed.' }
