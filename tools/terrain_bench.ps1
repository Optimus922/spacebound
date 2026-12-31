# CPU preparation only. Never start a window or change the source project.
param(
    [Parameter(Mandatory=$true)][string]$Godot,
    [switch]$Baseline
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$engine = (Resolve-Path -LiteralPath $Godot).Path
$version = & $engine --headless --version
if ($LASTEXITCODE -or $version -notmatch '^4\.6\.3\.stable') { throw "Expected Godot 4.6.3 console, got $version" }

$label = if ($Baseline) { '6f1be9d' } else { 'working' }
$run = Join-Path $repo ('.cache\terrain-{0}-{1}' -f $label,(Get-Date -Format yyyyMMdd-HHmmss-fff))
$project = Join-Path $run 'game'
New-Item -ItemType Directory -Path $run | Out-Null
Write-Host "Godot $version  $run"
if ($Baseline) {
    git -C $repo archive --format=tar -o "$run\baseline.tar" 6f1be9d game
    if ($LASTEXITCODE) { throw 'Missing baseline commit 6f1be9d' }
    tar.exe -xf "$run\baseline.tar" -C $run
    if ($LASTEXITCODE) { throw 'Cannot unpack baseline' }
    Copy-Item "$repo\game\tests\core_motion_bench.gd" "$project\tests"
} else {
    New-Item -ItemType Directory -Path $project | Out-Null
    Get-ChildItem "$repo\game" -Force -Exclude '.godot' | Copy-Item -Destination $project -Recurse
}
$view = "$project\scripts\view.gd"
$source = [IO.File]::ReadAllText($view)
$samples = @{}
$traces = @{}
$roaming = $env:APPDATA
$local = $env:LOCALAPPDATA
try {
    $env:APPDATA = "$run\roaming"
    $env:LOCALAPPDATA = "$run\local"
    New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    & $engine --headless --path $project --import --quiet *> "$run\import.log"
    if ($LASTEXITCODE -or (Select-String -Quiet -Path "$run\import.log" -Pattern 'ERROR|WARNING')) {
        throw "Check $run\import.log"
    }
    foreach ($round in 1,2) {
        foreach ($width in 1280,1920,2560) {
            $height = $width * 9 / 16
            $code = $source.Replace("VIEW_WIDTH := 1280","VIEW_WIDTH := $width").Replace("VIEW_HEIGHT := 720","VIEW_HEIGHT := $height")
            $code = $code.Replace("VIEW_FOCUS := Vector2(640, 360)", "VIEW_FOCUS := Vector2($($width/2), $($height/2))")
            [IO.File]::WriteAllText($view,$code)
            $log = "$run\$width-$round.log"
            & $engine --headless --path $project --fixed-fps 60 --script res://tests/core_motion_bench.gd *> $log
            $lines = Get-Content $log
            if ($LASTEXITCODE -or ($lines -match 'ERROR|WARNING') -or $lines[-1] -ne 'MOTION PASS') { throw "Check $log" }
            foreach ($line in $lines) {
                if ($line -match "^route=(\w+) width=$width seed=73109 draws=600 (liquid=\d+ coverage=\d+ trace=\d+)") {
                    $key = "$width/$($Matches[1])"
                    if ($round -eq 1) { $traces[$key] = $Matches[2] }
                    if ($traces[$key] -ne $Matches[2]) { throw "Trace mismatch in $log" }
                    Write-Host $line
                } elseif ($line -match '^sorted_us=(.+)') {
                    $times = $Matches[1] | ConvertFrom-Json
                    if ($times.Count -ne 600) { throw "Incomplete samples in $log" }
                    $samples[$key] += @($times)
                }
            }
        }
    }
    if ($samples.Count -ne 8) { throw 'Missing route or incorrect view dimensions' }
    foreach ($key in ($samples.Keys | Sort-Object)) {
        $values = $samples[$key] | Sort-Object
        if ($values.Count -ne 1200) { throw "Incomplete route $key" }
        $mean = ($values | Measure-Object -Average).Average
        $over = @($values | Where-Object { $_ -gt 16670 }).Count
        '{0} n=1200 mean={1:F3} p95={2:F3} p99={3:F3} max={4:F3} ms over={5} ({6:F2}%)' -f $key,($mean/1000),($values[1139]/1000),($values[1187]/1000),($values[-1]/1000),$over,($over/12)
    }
} finally {
    $env:APPDATA = $roaming
    $env:LOCALAPPDATA = $local
    [IO.File]::WriteAllText($view,$source)
}
