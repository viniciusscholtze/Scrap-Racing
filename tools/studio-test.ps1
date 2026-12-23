# Abre o Studio com build/Teste.rbxl, roda os testes dentro do jogo, fecha e mostra o resultado.
# Uso, depois de tools/check.sh: tools\studio-test.ps1
param([int]$TimeoutSeconds = 1020)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$place = Join-Path $root 'build\Teste.rbxl'
$log = Join-Path $root 'build\Teste.log'
if (Test-Path $log) { Remove-Item $log }

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1
$arguments = "-task RunScript -localPlaceFile `"$place`" -runScriptFile `"$root\tools\studio-session.luau`" -outputFile `"$log`" -quitAfterExecution"
$process = Start-Process $studio.FullName -ArgumentList $arguments -PassThru
if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
	Write-Output "passou de $TimeoutSeconds s; encerrando"
	Stop-Process -Id $process.Id -Confirm:$false
}
$lines = if (Test-Path $log) { Get-Content $log -Encoding UTF8 } else { @() }
$lines | Select-String '^\[|^     \S|^(Players|ServerScriptService|ReplicatedStorage|Workspace)\.' | ForEach-Object { $_.Line }
if (-not ($lines -match '^\[TESTE\] fim: \d+ passaram, 0 falharam')) {
	Write-Output 'TESTE NAO PASSOU'
	exit 1
}
