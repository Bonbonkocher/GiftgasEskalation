@echo off
chcp 65001 >nul
set OrdnerPfad=tools
set scriptName=GitHelferProgramm.ps1

powershell -NoExit -ExecutionPolicy Bypass -File "%~dp0%OrdnerPfad%\%scriptName%"