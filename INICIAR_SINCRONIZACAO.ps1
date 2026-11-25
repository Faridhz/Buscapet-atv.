$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$dartCommand = Get-Command dart -ErrorAction SilentlyContinue
$dart = if ($dartCommand) { $dartCommand.Source } else {
    'C:\flutter_windows_3.47.9-stable\flutter\bin\cache\dart-sdk\bin\dart.exe'
}
$dataPath = Join-Path $env:LOCALAPPDATA 'BuscaPET\Sincronizacao'
& $dart run tool/local_sync_server.dart $dataPath
exit $LASTEXITCODE
