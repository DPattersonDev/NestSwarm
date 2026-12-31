param(
    [Parameter(Mandatory=$true)][string]$GodotConsoleExe,
    [string]$OutputDirectory = (Join-Path ([System.IO.Path]::GetTempPath()) ("NestSwarm-Horizontal-Capture-" + (Get-Date -Format 'yyyyMMdd-HHmmss')))
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$godot = (Resolve-Path -LiteralPath $GodotConsoleExe).Path
if (-not (Test-Path -LiteralPath (Join-Path $repo 'project.godot') -PathType Leaf)) {
    throw 'Run this script from the WebReview folder of the horizontal review source.'
}
if (Test-Path -LiteralPath $OutputDirectory) {
    throw 'Choose a fresh output directory; existing captures will not be overwritten.'
}
$version = (& $godot --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $version -notmatch '^4\.8\.') {
    throw "Godot 4.8 editor console executable required. Got: $version"
}
New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
$out = (Resolve-Path -LiteralPath $OutputDirectory).Path
Push-Location $repo
try {
    & $godot --headless --editor --import --quit 2>&1 | Tee-Object -FilePath (Join-Path $out 'import.log')
    if ($LASTEXITCODE -ne 0) { throw 'Godot project import failed.' }
    foreach ($horizontal in @($false,$true)) {
        $kind = if ($horizontal) {'horizontal'} else {'vertical'}
        $launchArgs = @('--rendering-method','gl_compatibility','--resolution','844x340','--fixed-fps','60','--script','res://tests/horizontal_arena_smoke.gd','--','--mobile-battle-test')
        if ($horizontal) { $launchArgs += '--horizontal-arena-review' }
        $launchArgs += @("--capture-horizontal=$out",'100')
        & $godot @launchArgs 2>&1 | Tee-Object -FilePath (Join-Path $out "$kind.log")
        if ($LASTEXITCODE -ne 0) { throw "The $kind GUI battle or validation failed; inspect the log." }
        foreach ($frame in @(2,180,300)) {
            $captures = @(Get-ChildItem -LiteralPath $out -Filter "arena-$kind-*-$frame.png" -File)
            if ($captures.Count -ne 1 -or $captures[0].Length -eq 0) {
                throw "Expected one nonempty actual $kind PNG at frame $frame."
            }
        }
    }
    $a = @(Get-Content -LiteralPath (Join-Path $out 'vertical.log') | Where-Object {$_ -like 'TRACE *'})
    $b = @(Get-Content -LiteralPath (Join-Path $out 'horizontal.log') | Where-Object {$_ -like 'TRACE *'})
    if ($a.Count -le 0 -or $a.Count -ne $b.Count -or (Compare-Object -ReferenceObject $a -DifferenceObject $b -SyncWindow 0 -CaseSensitive)) {
        throw 'The two rendered battle traces differ; do not approve the visual.'
    }
    Write-Host "Six actual screenshots and identical traces saved to: $out"
} finally {
    Pop-Location
}
