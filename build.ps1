<#
.SYNOPSIS
    Baut die Lily58-Firmware lokal mit Docker.

.EXAMPLE
    .\build.ps1                 # linke + rechte Hälfte
    .\build.ps1 left            # nur links (reicht meist bei Keymap-Änderungen)
    .\build.ps1 left right reset
    .\build.ps1 -Pristine       # kompletter Neubau (nach Änderungen an build.yaml/Shields)
    .\build.ps1 -Update         # ZMK und Module neu laden (nach Änderungen an west.yml)

    Die .uf2-Dateien landen im Ordner .\firmware
#>
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [ValidateSet('left', 'right', 'reset')]
    [string[]]$Targets = @('left', 'right'),
    [switch]$Pristine,
    [switch]$Update
)

$ErrorActionPreference = 'Stop'
$image  = 'zmkfirmware/zmk-build-arm:3.5'   # passend zu ZMK v0.3
$volume = 'zmk-lily58-workspace'            # ZMK/Zephyr-Quellen + Build-Cache
$root   = $PSScriptRoot

docker info *> $null
if ($LASTEXITCODE -ne 0) { throw 'Docker läuft nicht. Bitte Docker Desktop starten.' }

New-Item -ItemType Directory -Force (Join-Path $root 'firmware') | Out-Null

$dockerArgs = @(
    'run', '--rm',
    '-v', "${volume}:/workspace",
    '-v', "$(Join-Path $root 'config'):/workspace/config",
    '-v', "$(Join-Path $root 'firmware'):/workspace/firmware",
    '-v', "$(Join-Path $root 'scripts'):/workspace/scripts:ro",
    '-e', "ZMK_PRISTINE=$([int][bool]$Pristine)",
    '-e', "ZMK_UPDATE=$([int][bool]$Update)",
    $image,
    'bash', '/workspace/scripts/build.sh'
) + $Targets

# Docker/west schreiben Fortschritt auf stderr. PowerShell 5.1 würde das mit 'Stop' als Fehler werten.
$ErrorActionPreference = 'Continue'
& docker @dockerArgs 2>&1 | ForEach-Object { "$_" }
$exitCode = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($exitCode -ne 0) { throw "Build fehlgeschlagen (Exit-Code $exitCode)." }

Write-Host "`nFertig:" -ForegroundColor Green
Get-ChildItem (Join-Path $root 'firmware') -Filter *.uf2 | ForEach-Object { Write-Host "  $($_.FullName)" }
