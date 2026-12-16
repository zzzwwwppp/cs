param(
    [string]$Godot='D:\godot\Godot_v4.6.1-stable_win64_console.exe',
    [string]$Blender='D:\blende\blender.exe',
    [string]$Python='D:\blende\5.3\python\bin\python.exe',
    [switch]$Capture
)
$ErrorActionPreference='Stop'
Push-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
function Confirm-HdStep([string]$stage) {
    if ($LASTEXITCODE -ne 0) { throw "Failed HD step $stage ($LASTEXITCODE)" }
}
try {
    & $Blender -b --factory-startup --python-exit-code 1 -P tools/hd/relief.py
    Confirm-HdStep 'Relief'
    & $Python tools/hd/bake.py
    Confirm-HdStep 'Maps'
    & $Blender -b --factory-startup --python-exit-code 1 -P tools/hd/build.py
    Confirm-HdStep 'Geometry'
    & $Godot --headless --path game --import
    Confirm-HdStep 'Import'
    Get-ChildItem game/assets/hd/textures -Filter *.png.import | ForEach-Object {
        $f=$_.FullName
        $old=[IO.File]::ReadAllText($f)
        $s=$old.Replace('compress/mode=0','compress/mode=2').Replace('mipmaps/generate=false','mipmaps/generate=true').Replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
        if ($_.Name.EndsWith('_normal.png.import')) { $s=$s.Replace('compress/normal_map=0','compress/normal_map=1') }
        if ($s -cne $old) { [IO.File]::WriteAllText($f,$s) }
    }
    & $Godot --headless --path game --import
    Confirm-HdStep 'VRAM textures'
    foreach ($test in 'bake_moves','hd_motion','hd_probe') {
        & $Godot --headless --path game --script "res://tests/$test.gd"
        Confirm-HdStep $test
    }
    & $Blender -b --factory-startup --python-exit-code 1 -P tools/hd/animation.py
    Confirm-HdStep 'Blender actions'
    if ($Capture) {
        & $Godot --path game --fixed-fps 60 --script res://tests/icons.gd -- hd
        Confirm-HdStep 'Icons'
        & $Godot --headless --path game --import
        Confirm-HdStep 'Icon import'
        & $Godot --path game --resolution 1920x1080 --fixed-fps 60 --script res://tests/hd_capture.gd
        Confirm-HdStep 'Captures'
        & $Godot --headless --path game --script res://tests/hd_gallery.gd
        Confirm-HdStep 'Contact sheets'
    }
} finally {
    Pop-Location
}
