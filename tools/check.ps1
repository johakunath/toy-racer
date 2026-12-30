# All local checks. Run before every handover:
#
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Quick     (parse + one race)
#
# 1. Godot 3 names: scripts must use Godot 4.7 APIs only.
# 2. Import + parse: every script, scene and resource must load. Gamepad mapping and menu flow tests.
# 3. Headless races on every track: the race scene runs by itself, with fake children at the controls.
#    Runs with --looks=1 also build what is only there for the eye (animals, lamps, confetti), so a mistake
#    in that code shows here too; the others skip it and are quicker.
# Exit code 0 = all good.

param([switch]$Quick)
. "$PSScriptRoot\common.ps1"
$failed = @()

function Report($name, $ok, $detail) {
    if ($ok) { Write-Host ("  PASS  " + $name) -ForegroundColor Green }
    else {
        Write-Host ("  FAIL  " + $name) -ForegroundColor Red
        if ($detail) { $detail | Select-Object -First 25 | ForEach-Object { Write-Host ("        " + $_) } }
        $script:failed += $name
    }
}

Write-Host "Toy Racer checks  (Godot: $(Get-GodotPath))"

# --- 1. No Godot 3 names -----------------------------------------------------------------------
$godot3 = '\b(KinematicBody|Spatial|RigidBody\b(?!3D)|PoolStringArray|PoolVector\w*Array|PoolIntArray|PoolRealArray|Tween\.new\(\)|yield\s*\(|\.instance\s*\(\)|export\s*\(|^\s*export\s+var|^\s*onready\s+var|^\s*tool\s*$|setget\b|\.connect\s*\(\s*"|move_and_slide\s*\([^)]|get_tree\(\)\.change_scene\s*\(|OS\.get_ticks_msec|rand_range\s*\(|\bdeg2rad\b|\brad2deg\b|stepify\s*\(|\.xform\s*\(|translation\b|rect_min_size|rect_position|margin_left|BUTTON_LEFT|KEY_CONTROL\b)'
$hits = @()
Get-ChildItem -Path (Join-Path $ProjectRoot 'scripts'), (Join-Path $ProjectRoot 'tools') -Recurse -Filter *.gd | ForEach-Object {
    $file = $_
    $n = 0
    Get-Content $file.FullName | ForEach-Object {
        $n++
        $code = ($_ -replace '#.*$', '')
        if ($code -match $godot3) { $hits += ("{0}:{1}: {2}" -f $file.Name, $n, $_.Trim()) }
    }
}
Report 'Godot 4.7 names only (no Godot 3 API)' ($hits.Count -eq 0) $hits

# --- 2. Import and parse -----------------------------------------------------------------------
$r = Invoke-Godot @('--headless', '--import')
$errors = Get-ScriptErrors $r.Output
Report 'Import project' ($errors.Count -eq 0) $errors

$r = Invoke-Godot @('--headless', '--script', 'res://tools/parse_check.gd')
$errors = Get-ScriptErrors $r.Output
$ok = ($r.Output -match 'PARSE CHECK: PASS') -and ($errors.Count -eq 0)
Report 'Parse every script, scene and resource' $ok (@($r.Output -split "`r?`n" | Where-Object { $_ -match 'PARSE CHECK|ERROR' }))

$r = Invoke-Godot @('--headless', '--script', 'res://tools/input_check.gd')
$errors = Get-ScriptErrors $r.Output
$ok = ($r.Output -match 'INPUT CHECK: PASS') -and ($errors.Count -eq 0)
Report 'Gamepad mapping: kid and full mode (simulated pad)' $ok (@($r.Output -split "`r?`n" | Where-Object { $_ -match 'INPUT CHECK|ERROR' }))

$r = Invoke-Godot @('--headless', '--fixed-fps', '60', '--script', 'res://tools/menu_check.gd')
$errors = Get-ScriptErrors $r.Output
$ok = ($r.Output -match 'MENU CHECK: PASS') -and ($errors.Count -eq 0)
Report 'Menu flow, two-player race, pause and map soundtracks' $ok (@($r.Output -split "`r?`n" | Where-Object { $_ -match 'MENU CHECK|ERROR' }))

$r = Invoke-Godot @('--headless', '--script', 'res://tools/drawn_track_check.gd')
$errors = Get-ScriptErrors $r.Output
$ok = ($r.Output -match 'DRAWN TRACK CHECK: PASS') -and ($errors.Count -eq 0)
Report 'Malen: scribbled lines become roads' $ok (@($r.Output -split "`r?`n" | Where-Object { $_ -match 'DRAWN TRACK CHECK|FAIL|ERROR' }))

# --- 3. Headless runs of the race scene --------------------------------------------------------
$scenarios = @(
    @{ Name = 'Kurvenkurs: 2 kids (hands off) + 3 AI, Kid speed'; Args = @('--track=kurvenkurs', '--input=none', '--speed=0') }
)
if (-not $Quick) {
    $scenarios += @(
        @{ Name = 'Waldkurs: 2 kids (hands off) + 3 AI, Kid speed';   Args = @('--track=waldkurs', '--input=none', '--speed=0') },
        @{ Name = 'Kurvenkurs: 2 kids holding left, Kid speed';       Args = @('--track=kurvenkurs', '--input=left', '--speed=0') },
        @{ Name = 'Waldkurs: 2 kids holding right, Kid speed';        Args = @('--track=waldkurs', '--input=right', '--speed=0') },
        @{ Name = 'Waldkurs: 2 kids mashing buttons, Normal speed';   Args = @('--track=waldkurs', '--input=random', '--speed=1') },
        @{ Name = 'Waldkurs: 1 kid steering well with gas, toy vehicles'; Args = @('--track=waldkurs', '--input=skilled', '--players=1', '--driver=4', '--speed=0') },
        @{ Name = 'Riesenrunde: 2 kids (hands off) + 3 AI, Kid speed'; Args = @('--track=riesenrunde', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Kurvenkurs: kid + full-mode driver, Fast speed';   Args = @('--track=kurvenkurs', '--control=mixed', '--input=right', '--speed=2', '--looks=1') },
        @{ Name = 'Riesenrunde: team race, kid + full-mode driver, Kid speed'; Args = @('--track=riesenrunde', '--control=mixed', '--input=none', '--speed=0', '--team=1', '--laps=2', '--looks=1') },
        @{ Name = 'Kurvenkurs: co-op, dad ahead tows the kid (magic rope) and gives him items, Kid speed'; Args = @('--track=kurvenkurs', '--control=mixed', '--input=none', '--speed=0', '--coop=1', '--laps=5', '--item=bubble') },
        @{ Name = 'Riesenrunde: co-op team race, kid mashing buttons on the rope, Kid speed'; Args = @('--track=riesenrunde', '--control=mixed', '--input=random', '--speed=0', '--coop=1', '--team=1', '--laps=2') },
        @{ Name = 'Kurvenkurs: a whole race of 5 laps, kid + full-mode driver, Normal speed'; Args = @('--track=kurvenkurs', '--control=mixed', '--input=none', '--speed=1', '--laps=5', '--seconds=400', '--looks=1') },
        @{ Name = 'Waldkurs: 1 full-mode driver, no AI';             Args = @('--track=waldkurs', '--players=1', '--control=full', '--ai=0', '--speed=1') },
        @{ Name = 'Kurvenkurs: free drive, 1 kid';                    Args = @('--track=kurvenkurs', '--players=1', '--mode=free') },
        @{ Name = 'Waldkurs: time trial, 1 full-mode driver';         Args = @('--track=waldkurs', '--players=1', '--control=full', '--mode=trial', '--speed=1') },
        @{ Name = 'Spielplatz-Runde: time trial twice, the kid meets his ghost'; Args = @('--track=spielplatz', '--players=1', '--input=random', '--mode=trial', '--speed=1', '--laps=1', '--ghost=1', '--looks=1') },
        @{ Name = 'Wohnzimmer: 2 kids (hands off) + 3 AI over the sofa and the table, Kid speed'; Args = @('--track=wohnzimmer', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Wohnzimmer: 2 kids holding left, Kid speed'; Args = @('--track=wohnzimmer', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Wohnzimmer: 2 kids mashing buttons (both jumps), Kid speed'; Args = @('--track=wohnzimmer', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Wohnzimmer: kid + full-mode driver, Fast speed';   Args = @('--track=wohnzimmer', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Gartenrunde: 2 kids (hands off) + 3 AI over and under the bench, Kid speed'; Args = @('--track=gartenrunde', '--input=none', '--speed=0') },
        @{ Name = 'Gartenrunde: 2 kids holding right (bench, jump, bumps), Kid speed'; Args = @('--track=gartenrunde', '--input=right', '--speed=0') },
        @{ Name = 'Gartenrunde: 2 kids mashing buttons, Kid speed';     Args = @('--track=gartenrunde', '--input=random', '--speed=0') },
        @{ Name = 'Gartenrunde: kid + full-mode driver, Fast speed';    Args = @('--track=gartenrunde', '--control=mixed', '--input=left', '--speed=2', '--looks=1') },
        @{ Name = 'Weihnachtsrunde: 2 kids (hands off) + 3 AI up the spiral and over the sofa, Kid speed'; Args = @('--track=weihnachtsrunde', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Weihnachtsrunde: 2 kids holding left (spiral turns left), Kid speed'; Args = @('--track=weihnachtsrunde', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Weihnachtsrunde: kid + full-mode driver, Fast speed'; Args = @('--track=weihnachtsrunde', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Spielplatz: 2 kids (hands off) + 3 AI, tube slide and seesaw jump, Kid speed'; Args = @('--track=spielplatz', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Spielplatz: 2 kids holding left (down the open slide), Kid speed'; Args = @('--track=spielplatz', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Spielplatz: 2 kids mashing buttons, Kid speed'; Args = @('--track=spielplatz', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Spielplatz: kid + full-mode driver, Fast speed'; Args = @('--track=spielplatz', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Sandburg: 2 kids (hands off) + 3 AI, pier, castle wall and jump, Kid speed'; Args = @('--track=sandburg_strand', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Sandburg: 2 kids holding left, Kid speed'; Args = @('--track=sandburg_strand', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Sandburg: 2 kids mashing buttons, Kid speed'; Args = @('--track=sandburg_strand', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Sandburg: kid + full-mode driver, Fast speed'; Args = @('--track=sandburg_strand', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Dino-Vulkan: 2 kids (hands off) + 3 AI, round the crater and over the jump, Kid speed'; Args = @('--track=dino_vulkan', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Dino-Vulkan: 2 kids holding left, Kid speed'; Args = @('--track=dino_vulkan', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Dino-Vulkan: 2 kids mashing buttons, Kid speed'; Args = @('--track=dino_vulkan', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Dino-Vulkan: kid + full-mode driver, Fast speed'; Args = @('--track=dino_vulkan', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Sternenbahn: 2 kids (hands off) + 3 AI, round the planets and over both jumps, Kid speed'; Args = @('--track=sternenbahn', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Sternenbahn: 2 kids holding left, Kid speed'; Args = @('--track=sternenbahn', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Sternenbahn: 2 kids mashing buttons, Kid speed'; Args = @('--track=sternenbahn', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Sternenbahn: kid + full-mode driver, Fast speed'; Args = @('--track=sternenbahn', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Piratenbad: 2 kids (hands off) + 3 AI, over the ship and through the washing machine, Kid speed'; Args = @('--track=piratenbad', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Piratenbad: 2 kids holding left, Kid speed'; Args = @('--track=piratenbad', '--input=left', '--speed=0', '--laps=2') },
        @{ Name = 'Piratenbad: 2 kids mashing buttons, Kid speed'; Args = @('--track=piratenbad', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Piratenbad: kid + full-mode driver, Fast speed'; Args = @('--track=piratenbad', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--looks=1') },
        @{ Name = 'Bergab: 2 kids (hands off) + 3 AI, summit to lake, Kid speed'; Args = @('--track=bergab', '--input=none', '--speed=0', '--seconds=300') },
        @{ Name = 'Bergab: 2 kids holding left, Kid speed'; Args = @('--track=bergab', '--input=left', '--speed=0', '--seconds=300') },
        @{ Name = 'Bergab: 2 kids mashing buttons, Kid speed'; Args = @('--track=bergab', '--input=random', '--speed=0', '--seconds=300') },
        @{ Name = 'Bergab: down, up with the cable car and down again, kid + full-mode driver, Fast speed'; Args = @('--track=bergab', '--control=mixed', '--input=right', '--speed=2', '--laps=2', '--seconds=360', '--looks=1') },
        @{ Name = 'Stadtrennen: 2 kids (hands off) + 3 AI, Kid speed'; Args = @('--track=stadtrennen', '--input=none', '--speed=0', '--laps=2', '--seconds=300') },
        @{ Name = 'Stadtrennen: 2 kids holding left, Kid speed'; Args = @('--track=stadtrennen', '--input=left', '--speed=0', '--laps=2', '--seconds=300') },
        @{ Name = 'Stadtrennen: 2 kids mashing buttons, Kid speed'; Args = @('--track=stadtrennen', '--input=random', '--speed=0', '--laps=2', '--seconds=300') },
        @{ Name = 'Stadtrennen at night: kid + full-mode driver, Fast speed'; Args = @('--track=stadtrennen', '--control=mixed', '--weather=2', '--input=right', '--speed=2', '--laps=2', '--seconds=300', '--looks=1') },
        @{ Name = 'Stadtrennen: free drive, kid steering well (gets rings)'; Args = @('--track=stadtrennen', '--mode=free', '--players=1', '--input=skilled', '--speed=1', '--seconds=150') },
        @{ Name = 'Sofasprung: 2 kids (hands off) + 3 AI, Kid speed'; Args = @('--track=sofasprung', '--input=none', '--speed=0', '--laps=2', '--seconds=240') },
        @{ Name = 'Sofasprung: 2 kids holding left, Kid speed'; Args = @('--track=sofasprung', '--input=left', '--speed=0', '--laps=2', '--seconds=240') },
        @{ Name = 'Sofasprung: 2 kids mashing buttons, Kid speed'; Args = @('--track=sofasprung', '--input=random', '--speed=0', '--laps=2', '--seconds=240') },
        @{ Name = 'Sofasprung in the evening: kid + full-mode driver, Fast speed'; Args = @('--track=sofasprung', '--control=mixed', '--weather=2', '--input=right', '--speed=2', '--laps=2', '--seconds=240', '--looks=1') },
        @{ Name = 'Sofasprung: free drive, kid steering well (gets rings)'; Args = @('--track=sofasprung', '--mode=free', '--players=1', '--input=skilled', '--speed=1', '--seconds=120') },
        @{ Name = 'Kurvenkurs in the rain: 2 kids mashing buttons, Kid speed'; Args = @('--track=kurvenkurs', '--weather=1', '--input=random', '--speed=0', '--laps=2') },
        @{ Name = 'Riesenrunde at night (lanterns): kid + full-mode driver, Normal speed'; Args = @('--track=riesenrunde', '--weather=2', '--control=mixed', '--input=none', '--speed=1', '--laps=2', '--looks=1') },
        @{ Name = 'Sternenbahn at night (lanterns): 2 kids (hands off), Kid speed'; Args = @('--track=sternenbahn', '--weather=2', '--input=none', '--speed=0', '--laps=2') },
        @{ Name = 'Pokal: three races in a row, kid + full-mode driver, Kid speed'; Args = @('--cup=1', '--control=mixed', '--input=none', '--speed=0', '--looks=1') },
        @{ Name = 'Everybody a giant: 2 kids mashing buttons on Wohnzimmer, Kid speed'; Args = @('--track=wohnzimmer', '--item=giant', '--input=random', '--speed=0', '--laps=2', '--looks=1') },
        @{ Name = 'Rainbows on the road: kid + full-mode driver on Dino-Vulkan'; Args = @('--track=dino_vulkan', '--item=rainbow', '--control=mixed', '--speed=1', '--laps=1', '--looks=1') },
        @{ Name = 'Podium: his own key makes his own kart hop'; Args = @('--track=kurvenkurs', '--input=tap', '--speed=2', '--laps=1') },
        @{ Name = 'Pokal with a surprise: 2 kids mashing buttons, Fast speed'; Args = @('--cup=geschenk', '--input=random', '--speed=2', '--laps=2') },
        @{ Name = 'Wohnzimmer: free drive, kid steering well (gets rings)'; Args = @('--track=wohnzimmer', '--players=1', '--mode=free', '--input=skilled') },
        @{ Name = 'Riesenrunde: free drive, kid + Papa (rings, catch Papa)'; Args = @('--track=riesenrunde', '--mode=free', '--control=mixed', '--input=none', '--looks=1') },
        @{ Name = 'Sandkasten: a whole round, 2 kids (hands off), Kid speed'; Args = @('--mode=explore', '--world=sandkasten', '--input=none', '--speed=0') },
        @{ Name = 'Sandkasten: 1 kid holding left, Kid speed'; Args = @('--mode=explore', '--world=sandkasten', '--players=1', '--input=left', '--speed=0') },
        @{ Name = 'Sandkasten at night: 2 kids mashing buttons, Kid speed'; Args = @('--mode=explore', '--world=sandkasten', '--weather=2', '--input=random', '--speed=0') },
        @{ Name = 'Sandkasten: kid + full-mode driver, Fast speed'; Args = @('--mode=explore', '--world=sandkasten', '--control=mixed', '--input=random', '--speed=2', '--looks=1') },
        @{ Name = 'Verstecken (living room): 1 kid (hands off) finds four toys, Gute Nacht'; Args = @('--mode=hide', '--world=wohnzimmer', '--players=1', '--input=none', '--speed=0') },
        @{ Name = 'Verstecken (living room): kid + Papa take turns, Kid speed'; Args = @('--mode=hide', '--world=wohnzimmer', '--control=mixed', '--input=none', '--speed=0', '--looks=1') },
        @{ Name = 'Verstecken (toy town): 2 kids holding left, Kid speed'; Args = @('--mode=hide', '--world=spielzeugstadt', '--input=left', '--speed=0', '--seconds=560') },
        @{ Name = 'Verstecken (toy town): 1 kid (hands off), Kid speed'; Args = @('--mode=hide', '--world=spielzeugstadt', '--players=1', '--input=none', '--speed=0') },
        @{ Name = 'Verstecken (garden) at night: 2 kids mashing buttons, Kid speed'; Args = @('--mode=hide', '--world=garten', '--weather=2', '--input=random', '--speed=0') },
        @{ Name = 'Verstecken (garden): two full-mode drivers, Fast speed'; Args = @('--mode=hide', '--world=garten', '--control=full', '--input=skilled', '--speed=2') },
        @{ Name = 'Verstecken (Kinderzimmer): 2 kids (hands off), Kid speed'; Args = @('--mode=hide', '--world=kinderzimmer', '--input=none', '--speed=0') },
        @{ Name = 'Verstecken (Kinderzimmer) with the lamp off: 1 kid holding left, Kid speed'; Args = @('--mode=hide', '--world=kinderzimmer', '--weather=2', '--players=1', '--input=left', '--speed=0') },
        @{ Name = 'Fangen (living room): 1 kid (hands off) and a toy, Gute Nacht'; Args = @('--mode=tag', '--world=wohnzimmer', '--players=1', '--input=none', '--speed=0') },
        @{ Name = 'Fangen (living room): 2 kids holding left, Kid speed'; Args = @('--mode=tag', '--world=wohnzimmer', '--input=left', '--speed=0') },
        @{ Name = 'Fangen (toy town): 2 kids mashing buttons, Kid speed'; Args = @('--mode=tag', '--world=spielzeugstadt', '--input=random', '--speed=0') },
        @{ Name = 'Fangen (toy town) at night: 1 kid holding left and a toy, Kid speed'; Args = @('--mode=tag', '--world=spielzeugstadt', '--players=1', '--input=left', '--speed=0', '--weather=2', '--looks=1') },
        @{ Name = 'Fangen (garden): kid + Papa take turns, Kid speed'; Args = @('--mode=tag', '--world=garten', '--control=mixed', '--input=none', '--speed=0', '--looks=1') },
        @{ Name = 'Fangen (garden): two full-mode drivers, Fast speed'; Args = @('--mode=tag', '--world=garten', '--control=full', '--input=skilled', '--speed=2') },
        @{ Name = 'Fangen (Kinderzimmer): 1 kid mashing buttons and a toy, Kid speed'; Args = @('--mode=tag', '--world=kinderzimmer', '--players=1', '--input=random', '--speed=0') },
        @{ Name = 'Fangen (Kinderzimmer) in the rain: kid + full-mode driver, Normal speed'; Args = @('--mode=tag', '--world=kinderzimmer', '--weather=1', '--control=mixed', '--input=random', '--speed=1') },
        @{ Name = 'Malen: 2 kids (hands off) paint a line and race on it, Kid speed'; Args = @('--mode=draw', '--input=none', '--speed=0', '--laps=3') },
        @{ Name = 'Malen: 2 kids holding left paint and race, Kid speed'; Args = @('--mode=draw', '--input=left', '--speed=0', '--laps=3') },
        @{ Name = 'Malen: 2 kids mashing buttons paint and race, Kid speed'; Args = @('--mode=draw', '--input=random', '--speed=0', '--laps=3') },
        @{ Name = 'Malen: kid + full-mode driver paint and race, Fast speed'; Args = @('--mode=draw', '--control=mixed', '--input=left', '--speed=2', '--laps=3', '--looks=1') },
        @{ Name = 'Malen: 1 kid alone paints and races, in the rain'; Args = @('--mode=draw', '--players=1', '--input=random', '--speed=0', '--laps=3', '--weather=1') },
        @{ Name = 'Baustelle: 2 kids mashing buttons build the road, Kid speed'; Args = @('--mode=site', '--input=random', '--from=road', '--upto=road', '--seconds=800') },
        @{ Name = 'Baustelle: 2 kids holding left build the road, Kid speed'; Args = @('--mode=site', '--input=left', '--from=road', '--upto=road', '--seconds=900') },
        @{ Name = 'Baustelle: the house, 2 kids mashing buttons'; Args = @('--mode=site', '--input=random', '--from=house', '--upto=house', '--seconds=900') },
        @{ Name = 'Baustelle: the tower, kid + full-mode driver'; Args = @('--mode=site', '--input=skilled', '--control=mixed', '--from=tower', '--upto=tower', '--looks=1') },
        @{ Name = 'Baustelle: the lake, 1 kid alone'; Args = @('--mode=site', '--input=skilled', '--players=1', '--from=lake', '--upto=lake') },
        @{ Name = 'Baustelle: the jump and the bridge, 2 drivers'; Args = @('--mode=site', '--input=skilled', '--from=hill', '--upto=bridge') },
        @{ Name = 'Baustelle: the playground, 2 kids mashing buttons'; Args = @('--mode=site', '--input=random', '--from=playground', '--upto=playground', '--seconds=900') },
        @{ Name = 'Baustelle: everything is built, 2 kids mashing buttons dig about'; Args = @('--mode=site', '--input=random', '--free=1', '--seconds=60') },
        @{ Name = 'Baustelle: they stop in the middle and go on another evening'; Args = @('--mode=site', '--input=skilled', '--from=house', '--resume=1') },
        @{ Name = 'Baustelle: hands off, then the bulldozers push nothing'; Args = @('--mode=site', '--input=none', '--from=road', '--lazy=1') },
        @{ Name = 'Baustelle: nobody presses a key, then nothing gets dug'; Args = @('--mode=site', '--input=skilled', '--from=house', '--lazy=1') },
        @{ Name = 'Painted track (round): 2 kids holding right, Kid speed'; Args = @('--mode=race', '--drawing=0', '--input=right', '--speed=0', '--laps=3') },
        @{ Name = 'Painted track (an eight, one bridge): 2 kids (hands off) + 3 AI, Kid speed'; Args = @('--mode=race', '--drawing=1', '--input=none', '--speed=0', '--laps=3') },
        @{ Name = 'Painted track (two bridges): 2 kids mashing buttons, Kid speed'; Args = @('--mode=race', '--drawing=2', '--input=random', '--speed=0', '--laps=3') },
        @{ Name = 'Painted track (a wild scribble): kid + full-mode driver, Fast speed'; Args = @('--mode=race', '--drawing=3', '--control=mixed', '--input=left', '--speed=2', '--laps=3') },
        @{ Name = 'Painted track (an eight) at night: 2 kids holding left, Normal speed'; Args = @('--mode=race', '--drawing=1', '--input=left', '--speed=1', '--laps=2', '--weather=2') },
        @{ Name = 'Entdecken: 2 kids (hands off), Kid speed, no helicopter'; Args = @('--mode=explore', '--input=none', '--speed=0') },
        @{ Name = 'Entdecken: 2 kids holding left, Kid speed';           Args = @('--mode=explore', '--input=left', '--speed=0') },
        @{ Name = 'Entdecken: 2 kids mashing buttons for 150 s, Kid speed'; Args = @('--mode=explore', '--input=random', '--speed=0', '--seconds=150') },
        @{ Name = 'Entdecken: 1 kid steering well finds all 8, Gute Nacht'; Args = @('--mode=explore', '--players=1', '--input=skilled', '--finish=1', '--seconds=300') },
        @{ Name = 'Entdecken at night: kid + Papa find all 8 (friends get their things)'; Args = @('--mode=explore', '--weather=2', '--control=mixed', '--input=none', '--finish=1', '--seconds=300', '--looks=1') },
        @{ Name = 'Spielzeugstadt: 2 kids (hands off), Kid speed, no helicopter'; Args = @('--mode=explore', '--world=spielzeugstadt', '--input=none', '--speed=0') },
        @{ Name = 'Spielzeugstadt: 2 kids mashing buttons for 150 s, Kid speed'; Args = @('--mode=explore', '--world=spielzeugstadt', '--input=random', '--speed=0', '--seconds=150') },
        @{ Name = 'Spielzeugstadt: 1 kid steering well finds all 8 (roof, bridge, shop, car wash), Gute Nacht'; Args = @('--mode=explore', '--world=spielzeugstadt', '--players=1', '--input=skilled', '--finish=1', '--seconds=300') },
        @{ Name = 'Spielzeugstadt at night (lanterns): kid + Papa find all 8'; Args = @('--mode=explore', '--world=spielzeugstadt', '--weather=2', '--control=mixed', '--input=none', '--finish=1', '--seconds=300', '--looks=1') },
        @{ Name = 'Spielzeugstadt: kid holding gas goes up the car park spiral to the sock, down and home'; Args = @('--mode=explore', '--world=spielzeugstadt', '--players=1', '--input=gas', '--speed=0', '--start_at=-90.75,8,0', '--found=8', '--leave=sock', '--expect=sock', '--finish=1', '--seconds=90') },
        @{ Name = 'Spielzeugstadt: kid mashing buttons inside the spiral, no helicopter'; Args = @('--mode=explore', '--world=spielzeugstadt', '--players=1', '--input=random', '--speed=0', '--seed=3', '--start_at=-99.35,47.2,-1.5,1.6', '--seconds=90') },
        @{ Name = 'Spielzeugstadt: kid holding gas on the car park roof drives down the spiral to the Duplo shop'; Args = @('--mode=explore', '--world=spielzeugstadt', '--players=1', '--input=gas', '--speed=0', '--start_at=-70,30,1.57,10.2', '--found=8', '--leave=remote', '--expect=remote', '--seconds=90') },
        @{ Name = 'Garten: 2 kids (hands off), Kid speed, no helicopter'; Args = @('--mode=explore', '--world=garten', '--input=none', '--speed=0') },
        @{ Name = 'Garten: 2 kids holding left, Kid speed'; Args = @('--mode=explore', '--world=garten', '--input=left', '--speed=0') },
        @{ Name = 'Garten: 2 kids mashing buttons for 150 s, Kid speed'; Args = @('--mode=explore', '--world=garten', '--input=random', '--speed=0', '--seconds=150') },
        @{ Name = 'Garten: 1 kid steering well finds all 8 (tree house, maze, bean tunnel, pond), Gute Nacht'; Args = @('--mode=explore', '--world=garten', '--players=1', '--input=skilled', '--finish=1', '--seconds=300') },
        @{ Name = 'Garten in the rain: kid + Papa find all 8'; Args = @('--mode=explore', '--world=garten', '--weather=1', '--control=mixed', '--input=none', '--finish=1', '--seconds=300', '--looks=1') },
        @{ Name = 'Garten: two full-mode drivers at Fast speed find all 8, no helicopter'; Args = @('--mode=explore', '--world=garten', '--control=full', '--input=skilled', '--speed=2', '--seed=1', '--finish=1', '--seconds=200') },
        @{ Name = 'Garten: kid holding gas goes up round the oak to the kite in the tree house and home'; Args = @('--mode=explore', '--world=garten', '--players=1', '--input=gas', '--speed=0', '--start_at=-10.75,-50,0', '--found=8', '--leave=kite', '--expect=kite', '--finish=1', '--seconds=90') },
        @{ Name = 'Garten: kid holding gas in the tree house takes the slide down to the watering can'; Args = @('--mode=explore', '--world=garten', '--players=1', '--input=gas', '--speed=0', '--start_at=12,-30,0,10.2', '--found=8', '--leave=can', '--expect=can', '--seconds=60') },
        @{ Name = 'Garten: kid mashing buttons on the way up, no helicopter'; Args = @('--mode=explore', '--world=garten', '--players=1', '--input=random', '--speed=0', '--seed=3', '--start_at=-11,-28,3.1,1.6', '--seconds=90') },
        @{ Name = 'Doors: 2 kids holding left through all four worlds and back, what they found stays'; Args = @('--mode=explore', '--tour=1', '--input=left', '--speed=0') },
        @{ Name = 'Doors: 1 kid mashing buttons, from the Kinderzimmer at night'; Args = @('--mode=explore', '--tour=1', '--world=kinderzimmer', '--players=1', '--input=random', '--speed=0', '--weather=2') },
        @{ Name = 'Doors: kid + full-mode driver, from the toy town at Fast speed in the rain'; Args = @('--mode=explore', '--tour=1', '--world=spielzeugstadt', '--control=mixed', '--input=none', '--speed=2', '--weather=1') },
        @{ Name = 'Kinderzimmer: 2 kids (hands off), Kid speed, no helicopter'; Args = @('--mode=explore', '--world=kinderzimmer', '--input=none', '--speed=0') },
        @{ Name = 'Kinderzimmer: 2 kids holding left, Kid speed'; Args = @('--mode=explore', '--world=kinderzimmer', '--input=left', '--speed=0') },
        @{ Name = 'Kinderzimmer: 2 kids mashing buttons for 150 s, Kid speed'; Args = @('--mode=explore', '--world=kinderzimmer', '--input=random', '--speed=0', '--seconds=150') },
        @{ Name = 'Kinderzimmer: 1 kid steering well finds all 8 (bed, cave, doll house), Gute Nacht'; Args = @('--mode=explore', '--world=kinderzimmer', '--players=1', '--input=skilled', '--finish=1', '--seconds=300') },
        @{ Name = 'Kinderzimmer: kid + Papa find all 8'; Args = @('--mode=explore', '--world=kinderzimmer', '--control=mixed', '--input=none', '--finish=1', '--seconds=300', '--looks=1') },
        @{ Name = 'Kinderzimmer: two full-mode drivers at Fast speed find all 8, no helicopter'; Args = @('--mode=explore', '--world=kinderzimmer', '--control=full', '--input=skilled', '--speed=2', '--seed=1', '--finish=1', '--seconds=200') },
        @{ Name = 'Kinderzimmer: kid holding gas goes up the ramp to the toothbrush on the bed and home'; Args = @('--mode=explore', '--world=kinderzimmer', '--players=1', '--input=gas', '--speed=0', '--start_at=2,46.4,-1.57,1.0', '--found=8', '--leave=toothbrush', '--expect=toothbrush', '--finish=1', '--seconds=90') },
        @{ Name = 'Kinderzimmer: kid holding gas on the bed takes the slide down to the spinning top'; Args = @('--mode=explore', '--world=kinderzimmer', '--players=1', '--input=gas', '--speed=0', '--start_at=-32,-35,1.6,8.6', '--found=8', '--leave=spinning_top', '--expect=spinning_top', '--seconds=60') },
        @{ Name = 'Kinderzimmer: kid mashing buttons on the ramp, no helicopter'; Args = @('--mode=explore', '--world=kinderzimmer', '--players=1', '--input=random', '--speed=0', '--seed=3', '--start_at=2,46.4,-1.57,1.0', '--seconds=90') },
        @{ Name = 'Einsatz: 1 kid, waits first: no job does itself does every mission, Feierabend'; Args = @('--mode=rescue', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids (hands off) do every mission, Feierabend'; Args = @('--mode=rescue', '--players=2', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid + Papa do every mission, Feierabend'; Args = @('--mode=rescue', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz: kid holds one key all the time, still arrives and gets home'; Args = @('--mode=rescue', '--mission=schaukel', '--players=1', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the fire still goes out'; Args = @('--mode=rescue', '--mission=baeckerei', '--players=2', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid mashing buttons brings the baby dinosaur home'; Args = @('--mode=rescue', '--mission=dino', '--players=1', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, second evening (cat, toothache, ducks): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=1', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, second evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=1', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the ducks still cross'; Args = @('--mode=rescue', '--mission=enten', '--players=2', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid mashing buttons gets the cat down'; Args = @('--mode=rescue', '--mission=katze', '--players=1', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the T-Rex still gets clean teeth'; Args = @('--mode=rescue', '--mission=zahnweh', '--players=1', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, third evening (digger, tractor, bin lorry): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=2', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, third evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=2', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the egg still hatches'; Args = @('--mode=rescue', '--mission=felsen', '--players=2', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the bus still comes out of the mud'; Args = @('--mode=rescue', '--mission=matsch', '--players=1', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid mashing buttons feeds the bin lorry'; Args = @('--mode=rescue', '--mission=muell', '--players=1', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, fourth evening (rocket, scarf, teddy): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=3', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, fourth evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=3', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons fly to the moon and back'; Args = @('--mode=rescue', '--mission=rakete', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the brachiosaurus still gets his scarf'; Args = @('--mode=rescue', '--mission=schal', '--players=1', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the teddy is still found'; Args = @('--mode=rescue', '--mission=teddy', '--players=2', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, fifth evening (flag thief, traffic light, foam): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=4', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, fifth evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=4', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons fly after the flag thief'; Args = @('--mode=rescue', '--mission=flagge', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the traffic still gets through'; Args = @('--mode=rescue', '--mission=ampel', '--players=1', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the foam still goes away'; Args = @('--mode=rescue', '--mission=schaum', '--players=2', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, sixth evening (building site: pit, concrete, house): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=5', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, sixth evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=5', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the pit still gets dug'; Args = @('--mode=rescue', '--mission=grube', '--players=1', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons pour the concrete'; Args = @('--mode=rescue', '--mission=beton', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the house still goes up'; Args = @('--mode=rescue', '--mission=haus', '--players=2', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, seventh evening (dinosaurs: egg, flowers, slide): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=6', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, seventh evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=6', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the egg still gets home'; Args = @('--mode=rescue', '--mission=wackelei', '--players=1', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons pick flowers'; Args = @('--mode=rescue', '--mission=blumen', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, everybody still slides down'; Args = @('--mode=rescue', '--mission=rutsche', '--players=2', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, eighth evening (flooded tunnel, ice-cream van, sleepy tree): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=7', '--players=1', '--input=none', '--speed=0', '--finish=1', '--lazy=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, eighth evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=7', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz, ninth evening (the car accident): 1 kid, waits first: no job does itself, Feierabend'; Args = @('--mode=rescue', '--evening=8', '--players=1', '--input=none', '--lazy=1', '--speed=0', '--finish=1', '--seconds=900', '--looks=1') },
        @{ Name = 'Einsatz, ninth evening: kid + Papa, Feierabend'; Args = @('--mode=rescue', '--evening=8', '--control=mixed', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons help at the accident'; Args = @('--mode=rescue', '--mission=unfall', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: kid holds one key, the tunnel still gets dry'; Args = @('--mode=rescue', '--mission=pumpe', '--players=1', '--input=right', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons throw ice cream'; Args = @('--mode=rescue', '--mission=eiswagen', '--players=2', '--input=random', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids hold one key each, the tree still stands up'; Args = @('--mode=rescue', '--mission=baum', '--players=2', '--input=left', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: the wish from the album first (concrete, then the house), Feierabend'; Args = @('--mode=rescue', '--wish=beton', '--players=1', '--input=none', '--speed=0', '--finish=1', '--seconds=900') },
        @{ Name = 'Einsatz: 2 kids mashing buttons for 200 s, Kid speed, no helicopter'; Args = @('--mode=rescue', '--players=2', '--input=random', '--speed=0', '--seconds=200') },
        @{ Name = 'Einsatz: two full-mode drivers at Fast speed'; Args = @('--mode=rescue', '--control=full', '--input=skilled', '--speed=2', '--finish=1', '--seconds=900') }
    )
    # Every track in data\tracks gets at least the hands-off kid race, also one added later.
    Get-ChildItem -Path (Join-Path $ProjectRoot 'data\tracks') -Filter *.tres | ForEach-Object {
        $id = $_.BaseName
        $covered = @($scenarios | Where-Object { $_.Args -contains "--track=$id" -and $_.Args -contains '--input=none' -and $_.Args -contains '--speed=0' })
        if ($covered.Count -eq 0) {
            $scenarios += @{ Name = "${id}: 2 kids (hands off) + 3 AI, Kid speed (track without its own scenario)"; Args = @("--track=$id", '--input=none', '--speed=0') }
        }
    }
}
foreach ($s in $scenarios) {
    $r = Invoke-Godot (@('--headless', '--fixed-fps', '60', 'res://scenes/race.tscn', '--', '--smoke') + $s.Args)
    $errors = @(Get-ScriptErrors $r.Output) + @(Get-EngineErrors $r.Output)
    $ok = ($r.Output -match 'SMOKE RESULT: PASS') -and ($errors.Count -eq 0) -and ($r.Code -eq 0)
    Report $s.Name $ok (@($r.Output -split "`r?`n" | Where-Object { $_ -match 'SMOKE|ERROR' }))
}

# --- Result ------------------------------------------------------------------------------------
if ($failed.Count -eq 0) {
    Write-Host "ALL CHECKS PASSED" -ForegroundColor Green
    exit 0
}
Write-Host ("CHECKS FAILED: " + ($failed -join '; ')) -ForegroundColor Red
exit 1
