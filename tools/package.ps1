param(
    [string]$Godot = 'H:\download\Chrome\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'game'
$dist = Join-Path $root 'build\Tidewake'
$exe = Join-Path $dist 'Tidewake.exe'
$zip = Join-Path $root 'build\Tidewake-0.2.0-win64.zip'
New-Item -ItemType Directory -Path $dist -Force | Out-Null

function Run-Godot {
    $lines = & $Godot --headless --path $project @args 2>&1
    $lines | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0 -or ($lines -match 'SCRIPT ERROR:|^ERROR:')) {
        throw 'Godot build or test failed'
    }
}

Run-Godot --import --quiet
Run-Godot --fixed-fps 60 --script res://tests/smoke.gd
Run-Godot --fixed-fps 60 --script res://tests/voyage.gd
Run-Godot --export-release Windows $exe --quiet
if (!(Test-Path -LiteralPath $exe)) { throw 'Missing game executable' }
Copy-Item -LiteralPath (Join-Path $root '试玩说明.txt') -Destination $dist -Force
foreach ($launcher in 'Voyage.cmd', 'Biomes.cmd', 'Trial.cmd', 'Cabin.cmd') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $launcher) -Destination $dist -Force
}
Copy-Item -LiteralPath (Join-Path $root 'notices') -Destination $dist -Recurse -Force
Compress-Archive -LiteralPath $dist -DestinationPath $zip -CompressionLevel Optimal -Force
Get-FileHash -Algorithm SHA256 -LiteralPath $exe,$zip | Format-List Path,Hash
