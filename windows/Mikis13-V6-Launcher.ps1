param(
    [Parameter(Mandatory=$false)]
    [string]$Game,

    [Parameter(Mandatory=$false)]
    [string]$SharpEmu
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot

$LogDir = Join-Path `
    $env:LOCALAPPDATA `
    "Mikis13\SharpEmu\logs"

New-Item `
    -ItemType Directory `
    -Force `
    $LogDir |
    Out-Null

$Log = Join-Path `
    $LogDir `
    ("run-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".log")

function Find-SharpEmu {

    param([string]$Requested)

    if (
        $Requested -and
        (Test-Path $Requested)
    ) {
        return (Resolve-Path $Requested).Path
    }

    $Candidates = Get-ChildItem `
        -Path $Root `
        -Recurse `
        -File `
        -Filter "SharpEmu.exe" `
        -ErrorAction SilentlyContinue

    if ($Candidates.Count -gt 0) {
        return $Candidates[0].FullName
    }

    throw `
      "SharpEmu.exe niet gevonden. Pak eerst de V6 Windows artifact uit."
}

function Test-Vulkan {

    $Vk = Get-Command `
        vulkaninfo `
        -ErrorAction SilentlyContinue

    if ($Vk) {

        Write-Host ""
        Write-Host "=== Vulkan ==="

        & $Vk.Source --summary 2>&1 |
          Select-Object -First 40

    } else {

        Write-Warning `
          "vulkaninfo niet gevonden. Zorg voor een actuele Vulkan GPU-driver."
    }
}

$Exe = Find-SharpEmu $SharpEmu

Write-Host ""
Write-Host "================================"
Write-Host " MIKIS13 PS5 RUNTIME V6"
Write-Host "================================"

Write-Host "SharpEmu:"
Write-Host $Exe

Test-Vulkan

if (-not $Game) {

    $Game = Read-Host `
      "Pad naar je legaal verkregen PS5 eboot.bin"
}

if (-not (Test-Path $Game -PathType Leaf)) {

    throw "Gamebestand niet gevonden: $Game"
}

if (
    [IO.Path]::GetFileName($Game).ToLowerInvariant() `
    -ne "eboot.bin"
) {

    Write-Warning `
      "SharpEmu verwacht normaal een eboot.bin."
}

Write-Host ""
Write-Host "Game:"
Write-Host $Game

Write-Host ""
Write-Host "Log:"
Write-Host $Log

Write-Host ""
Write-Host "=== EMULATOR START ==="

& $Exe $Game 2>&1 |
    Tee-Object -FilePath $Log

$Code = $LASTEXITCODE

Write-Host ""
Write-Host "=== V6 LOGANALYSE ==="

$Patterns = @(
    "exception",
    "fatal",
    "unhandled",
    "vulkan",
    "device lost",
    "not implemented",
    "unsupported",
    "sceVideoOut",
    "AGC"
)

foreach ($Pattern in $Patterns) {

    $Hits = Select-String `
        -Path $Log `
        -Pattern $Pattern `
        -SimpleMatch `
        -ErrorAction SilentlyContinue |
        Select-Object -Last 5

    if ($Hits) {

        Write-Host ""
        Write-Host "[$Pattern]"

        $Hits |
          ForEach-Object {
              Write-Host $_.Line
          }
    }
}

if ($Code -ne 0) {

    Write-Warning `
      "SharpEmu stopte met exitcode $Code."

    Write-Warning `
      "Dit betekent niet automatisch dat je gamebestand defect is."
}

exit $Code
