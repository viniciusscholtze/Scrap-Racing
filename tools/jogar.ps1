# Abre a versão mais nova do jogo já rodando. É o que o JOGAR.bat e o atalho da Área de Trabalho chamam.
#   -CriarAtalho   só cria o atalho "Scrap Racing" na Área de Trabalho
param([switch]$CriarAtalho)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Show-Problem([string]$text) {
	Add-Type -AssemblyName System.Windows.Forms
	[void][Windows.Forms.MessageBox]::Show($text, 'Scrap Racing', 'OK', 'Warning')
	exit 1
}

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $studio) { Show-Problem 'O Roblox Studio não está instalado neste computador.' }

$file = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Scrap Racing.lnk'

function Save-Shortcut {
	$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($file)
	$shortcut.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
	$shortcut.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File `"$PSCommandPath`""
	$shortcut.WorkingDirectory = $root
	$shortcut.WindowStyle = 7
	$shortcut.IconLocation = "$($studio.FullName),0"
	$shortcut.Description = 'Abre a versão mais nova do Scrap Racing'
	$shortcut.Save()
}

if ($CriarAtalho) {
	Save-Shortcut
	Write-Output "criado: $file"
	exit 0
}

# Compara como número de versão: a 1.10 é mais nova que a 1.9.
$place = Get-ChildItem (Join-Path $root 'place') -Filter 'ScrapRacing-v*.rbxl' -ErrorAction SilentlyContinue |
	Where-Object { $_.BaseName -match '-v\d+\.\d+$' } |
	Sort-Object { [version]($_.BaseName -replace '^.*-v', '') } -Descending | Select-Object -First 1
if (-not $place) { Show-Problem 'Não encontrei o arquivo do jogo na pasta "place".' }

$arguments = "-task RunScript -localPlaceFile `"$($place.FullName)`" -runScriptFile `"$root\tools\play-session.luau`" -quitAfterExecution"
$process = Start-Process $studio.FullName -ArgumentList $arguments -PassThru
# O ícone vem do Studio, que muda de pasta a cada atualização.
if (Test-Path $file) { Save-Shortcut }
Write-Output "$($place.Name) (processo $($process.Id))"
