# Creates a CONN shortcut on the Desktop and in the Start menu, with the CONN
# icon. CONN opens without a console window. Run make_conn_shortcut.bat, or:
#   powershell -NoProfile -ExecutionPolicy Bypass -File make_conn_shortcut.ps1
# Run it again after moving the CMO_LLM_Bridge folder.

$ErrorActionPreference = 'Stop'
$pkg    = Split-Path -Parent $MyInvocation.MyCommand.Path
$script = Join-Path $pkg 'conn_ui.py'
$icon   = Join-Path $pkg 'conn\assets\conn.ico'
if (-not (Test-Path $script)) { throw "conn_ui.py was not found in $pkg" }

# Python without a console: the py launcher first, then pythonw on PATH
$target = @(
    (Join-Path $env:SystemRoot 'pyw.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Python\Launcher\pyw.exe')
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $target) {
    $cmd = Get-Command pythonw.exe -ErrorAction SilentlyContinue
    if ($cmd) { $target = $cmd.Source }
}
if (-not $target) {
    throw 'Python was not found. Install Python 3 from python.org with "Add python.exe to PATH" ticked, then run this again.'
}

$shell = New-Object -ComObject WScript.Shell
$places = @(
    [Environment]::GetFolderPath('Desktop'),
    [Environment]::GetFolderPath('Programs')
)
foreach ($dir in $places) {
    if (-not $dir) { continue }
    $path = Join-Path $dir 'CONN.lnk'
    $lnk = $shell.CreateShortcut($path)
    $lnk.TargetPath       = $target
    $lnk.Arguments        = '"' + $script + '"'
    $lnk.WorkingDirectory = $pkg
    $lnk.IconLocation     = $icon + ',0'
    $lnk.Description      = 'CONN - CMO LLM Bridge'
    $lnk.Save()
    Write-Host "Shortcut written: $path"
}
Write-Host "Python used: $target"
