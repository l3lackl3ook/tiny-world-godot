@echo off
rem Starts the game. Set GODOT to the full path of Godot 4.7 if it is not found.
cd /d "%~dp0"
set "FOUND="
if defined GODOT if exist "%GODOT%" set "FOUND=%GODOT%"
if not defined FOUND for %%F in (Godot_v4.7*win64.exe "%USERPROFILE%\Desktop\Godot_v4.7*win64.exe") do set "FOUND=%%~fF"
if not defined FOUND for %%F in (godot4.exe godot.exe) do if not "%%~$PATH:F"=="" set "FOUND=%%~$PATH:F"
if not defined FOUND (
  echo Godot 4.7 was not found. Set GODOT to its full path and try again.
  pause
  exit /b 1
)
if not exist .godot\imported "%FOUND%" --headless --path . --import
start "" "%FOUND%" --path .
