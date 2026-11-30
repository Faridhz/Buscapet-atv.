$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot\..

$flutter = 'C:\flutter_windows_3.47.9-stable\flutter\bin\flutter.bat'
if (-not (Test-Path -LiteralPath $flutter)) {
    $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    if ($null -eq $flutterCommand) {
        throw 'Flutter não foi encontrado. Ajuste o caminho em tool/build_release.ps1.'
    }
    $flutter = $flutterCommand.Source
}

$pubspec = Get-Content -Raw -LiteralPath 'pubspec.yaml'
if ($pubspec -notmatch '(?m)^version:\s+(?<version>\d+\.\d+\.\d+)\+(?<build>\d+)\s*$') {
    throw 'pubspec.yaml não contém uma versão válida.'
}
$version = $Matches.version
$build = $Matches.build
Write-Host "Gerando buscaPET $version+$build a partir de pubspec.yaml"

function Invoke-Flutter {
    param([Parameter(Mandatory = $true)][string[]]$Arguments)
    & $flutter @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter falhou (exit $LASTEXITCODE): flutter $($Arguments -join ' ')"
    }
}

Invoke-Flutter @('clean')
Invoke-Flutter @('pub', 'get')
Invoke-Flutter @('build', 'apk', '--release', '--build-name', $version, '--build-number', $build)
Invoke-Flutter @('build', 'web', '--release', '--pwa-strategy=none')

Write-Host 'Release gerada. O build Web não inclui service worker persistente; publique o conteúdo de build/web.'
