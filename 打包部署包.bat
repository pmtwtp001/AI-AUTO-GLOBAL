@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0打包部署包.ps1"
if %errorlevel% neq 0 (
    echo.
    echo 打包失败，请检查 PowerShell 输出。
    pause
    exit /b 1
)
echo.
pause