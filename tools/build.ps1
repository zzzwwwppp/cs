param(
    [string]$Godot = 'D:\godot\Godot_v4.6.1-stable_win64_console.exe',
    [string]$Blender = 'D:\blende\blender.exe',
    [switch]$RebuildModels
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    New-Item -Type Directory -Force -Path build,.work | Out-Null
    if ($RebuildModels) {
        foreach ($script in 'tools\model.py','tools\kit.py','tools\districts.py') {
            & $Blender -b --factory-startup --python-exit-code 1 --python $script
            if ($LASTEXITCODE -ne 0) { throw "Blender model generation failed: $script" }
        }
    }
    $template = Join-Path $root '.work\windows_release_x86_64.exe'
    if (-not (Test-Path -LiteralPath $template)) {
        $installed = Join-Path $env:APPDATA 'Godot\export_templates\4.6.1.stable\windows_release_x86_64.exe'
        if (-not (Test-Path -LiteralPath $installed)) { throw 'Missing Godot 4.6.1 Windows x64 release template. See README.md.' }
        Copy-Item -LiteralPath $installed -Destination $template
    }
    & $Godot --headless --path game --import
    if ($LASTEXITCODE -ne 0) { throw 'Import failed' }
    & $Godot --headless --path game --export-release 'Windows Desktop' '../build/PortShift-V2.4.exe'
    if ($LASTEXITCODE -ne 0) { throw 'Export failed' }
    & $Godot --headless --path game --script (Join-Path $PSScriptRoot 'notices.gd')
    if ($LASTEXITCODE -ne 0) { throw 'Notice generation failed' }
    Copy-Item -LiteralPath 'PLAY.txt' -Destination 'build\PLAY.txt'
    Copy-Item -LiteralPath 'ART_LICENSES.md' -Destination 'build\ART_LICENSES.md'
    Compress-Archive -LiteralPath 'build\PortShift-V2.4.exe','build\PLAY.txt','build\NOTICE.txt','build\ART_LICENSES.md' -DestinationPath 'build\PortShift-V2.4-Win64.zip' -Force
    Get-ChildItem -LiteralPath build
} finally {
    Pop-Location
}
