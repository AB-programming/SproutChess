param([string]$Godot = (Join-Path $PSScriptRoot '.tools/godot/Godot_v4.5.1-stable_win64_console.exe'))
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Godot)) { throw 'Supply the Godot 4.5.1 console path with -Godot.' }
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$game = Join-Path $PSScriptRoot 'game'
$build = Join-Path $PSScriptRoot 'dist/SproutChess'
$reports = Join-Path $PSScriptRoot 'artifacts'
New-Item -ItemType Directory -Force -Path $build,$reports | Out-Null

function Invoke-SproutGodot([string]$Task, [string[]]$Options) {
    $log = Join-Path $reports "$Task.log"
    & $Godot --headless --path $game --log-file $log @Options
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:')) { throw "Failed $Task. See $log" }
}
Invoke-SproutGodot 'simulation' @('-s', 'tests/simulation.gd')
Invoke-SproutGodot 'campaign' @('-s', 'tests/campaign.gd')
Invoke-SproutGodot 'collection' @('-s','tests/collection.gd')
Invoke-SproutGodot 'winter' @('-s','tests/snow.gd')
Invoke-SproutGodot 'familiars' @('-s','tests/familiars.gd')
Invoke-SproutGodot 'replays' @('-s','tests/replays.gd')
Invoke-SproutGodot 'styles' @('-s','tests/styles.gd')
Invoke-SproutGodot 'squads' @('-s','tests/squads.gd')
Invoke-SproutGodot 'puzzles' @('-s','tests/puzzles.gd')
Invoke-SproutGodot 'wardrobe' @('-s','tests/wardrobe.gd')
Invoke-SproutGodot 'arena' @('-s','tests/arena.gd')
Invoke-SproutGodot 'arena-tour' @('--fixed-fps','60','--quit-after','8000','--','--tour','--fast','--arena')
if (-not (Select-String -LiteralPath (Join-Path $reports 'arena-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete arena test' }
Invoke-SproutGodot 'wardrobe-tour' @('--fixed-fps','60','--quit-after','6200','--','--tour','--fast','--wardrobe')
if (-not (Select-String -LiteralPath (Join-Path $reports 'wardrobe-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete wardrobe test' }
Invoke-SproutGodot 'puzzle-tour' @('--fixed-fps','60','--quit-after','6500','--','--tour','--fast','--puzzles')
if (-not (Select-String -LiteralPath (Join-Path $reports 'puzzle-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete puzzle test' }
Invoke-SproutGodot 'squad-tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--squads')
if (-not (Select-String -LiteralPath (Join-Path $reports 'squad-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete squad test' }
Invoke-SproutGodot 'style-tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--style')
if (-not (Select-String -LiteralPath (Join-Path $reports 'style-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete style test' }
Invoke-SproutGodot 'replay-tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--replay')
if (-not (Select-String -LiteralPath (Join-Path $reports 'replay-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete replay test' }
Invoke-SproutGodot 'spirit-tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--spirits')
if (-not (Select-String -LiteralPath (Join-Path $reports 'spirit-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete spirits test' }
Invoke-SproutGodot 'snow-tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--snow')
if (-not (Select-String -LiteralPath (Join-Path $reports 'snow-tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete winter test' }
Invoke-SproutGodot 'tour' @('--fixed-fps','60','--quit-after','5000','--','--tour','--fast','--workshop')
if (-not (Select-String -LiteralPath (Join-Path $reports 'tour.log') -Pattern 'TOUR failures=0')) { throw 'Incomplete campaign test' }
Invoke-SproutGodot 'export' @('--export-release','Windows Desktop','../dist/SproutChess/SproutChess.exe')
Invoke-SproutGodot 'licenses' @('-s','../tests/licenses.gd')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'docs/试玩说明.txt') -Destination $build
$files = foreach ($file in 'SproutChess.exe','SproutChess.pck','Godot-LICENSES.txt','试玩说明.txt') {
    Join-Path $build $file
}
Compress-Archive -LiteralPath $files -DestinationPath (Join-Path $PSScriptRoot 'dist/SproutChess-v0.11-Win64.zip') -Force
