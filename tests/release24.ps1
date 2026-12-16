# Run only the packaged offline match. Keep saved settings isolated.
param([string]$Executable = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build\PortShift-V2.4.exe'))
$ErrorActionPreference = 'Stop'
$homePath = Join-Path (Split-Path $PSScriptRoot -Parent) '.work\release-test'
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
    Select-String -LiteralPath $log -Pattern 'V24_|ERROR:|WARNING:|OpenGL API'
    if ($process.ExitCode -ne 0 -or $text -match 'ERROR:' -or $text -notmatch 'V24_START players=10' -or
        $text -notmatch 'V24_RESULT .*page=end' -or $text -notmatch 'V24_RESTART ok=true') {
        throw "Release check failed. See $log"
    }
} finally {
    $env:APPDATA = $before
    $env:LOCALAPPDATA = $beforeLocal
}
