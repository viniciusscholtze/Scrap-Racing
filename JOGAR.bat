@echo off
rem Abre a versao mais nova do jogo. Basta dar dois cliques.
start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "%~dp0tools\jogar.ps1"
