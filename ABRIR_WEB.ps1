$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
# Always keep the same origin so the browser can find the same local accounts.
Write-Host 'Abra http://localhost:8080 no seu Chrome habitual. Mantenha este processo aberto.'
& 'C:\flutter_windows_3.47.9-stable\flutter\bin\flutter.bat' run -d web-server --release --web-hostname localhost --web-port 8080
