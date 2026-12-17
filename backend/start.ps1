# The credential is decrypted only for this process, never printed.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$credPath = Join-Path $env:LOCALAPPDATA 'GameVault\GAMEVAULT_APP.xml'
$localPython = Join-Path $env:LOCALAPPDATA 'GameVault\web-env\Scripts\python.exe'
$python = if (Test-Path '.venv\Scripts\python.exe') { '.venv\Scripts\python.exe' }
          elseif (Test-Path $localPython) { $localPython }
          else { 'python' }
$old = $env:GAMEVAULT_PASSWORD
try {
    if (-not $old -and (Test-Path -LiteralPath $credPath)) {
        $credential = Import-Clixml -LiteralPath $credPath
        if ($credential.UserName -ne 'GAMEVAULT_APP') { throw 'Expected the application account.' }
        $env:GAMEVAULT_PASSWORD = $credential.GetNetworkCredential().Password
    }
    & $python -B app.py
} finally {
    $env:GAMEVAULT_PASSWORD = $old
}
