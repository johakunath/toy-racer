# All local checks. Run before every handover:
#
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Quick              (parse + one race)
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Only "Baustelle|Malen"
#
# Several runs at a time, each with a time limit. What is checked: tools\check.py and tools\scenarios.json.
# Exit code 0 = all good.

param([switch]$Quick, [int]$Jobs = 0, [string]$Only = '')
. "$PSScriptRoot\common.ps1"
$env:GODOT = Get-GodotPath
$env:PYTHONUTF8 = '1'
$options = @('-u', "$PSScriptRoot\check.py")
if ($Quick) { $options += '--quick' }
if ($Jobs -gt 0) { $options += @('--jobs', $Jobs) }
if ($Only) { $options += @('--only', $Only) }
& "$PSScriptRoot\.venv\Scripts\python.exe" @options
exit $LASTEXITCODE
