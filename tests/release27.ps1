# Run only the packaged offline match. Keep saved settings isolated.
param([string]$Executable = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build\PortShift-V2.7.exe'))
$ErrorActionPreference = 'Stop'
$homePath = Join-Path (Split-Path $PSScriptRoot -Parent) '.work\release27-test'
New-Item -ItemType Directory -Path $homePath -Force | Out-Null
$before = $env:APPDATA
$beforeLocal = $env:LOCALAPPDATA
try {
    $env:APPDATA = $homePath
    $env:LOCALAPPDATA = $homePath
    $log = Join-Path $homePath ("run-{0}.log" -f [Guid]::NewGuid())
    $arguments = @('--verbose','--log-file',('"{0}"' -f $log),'--quit-after','15000','--fixed-fps','60',
                   '--disable-vsync','--windowed','--resolution','1280x720','--','--offline-check')
    $process = Start-Process -FilePath (Resolve-Path -LiteralPath $Executable).Path -ArgumentList $arguments -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(180000)) {
        $process.CloseMainWindow() | Out-Null
        throw 'Offline test exceeded 180 seconds'
    }
    $text = Get-Content -LiteralPath $log -Raw
    Select-String -LiteralPath $log -Pattern 'V27_|ERROR:|WARNING:|OpenGL API'
    if ($process.ExitCode -ne 0 -or $text -match 'ERROR:' -or $text -notmatch 'V27_UI screens=11 icons=24' -or $text -notmatch 'V27_COMBAT head=0 absorbed=25 life_loss=38 assets=true' -or $text -notmatch 'V27_START players=10' -or
        $text -notmatch 'V27_RESULT .*page=end' -or $text -notmatch 'V27_RESTART ok=true' -or
        ([regex]::Matches($text,'V27_MAP [0-4] slots=\d+ textures=\d+ ok=true')).Count -ne 5) {
        throw "Release check failed. See $log"
    }
} finally {
    $env:APPDATA = $before
    $env:LOCALAPPDATA = $beforeLocal
}
