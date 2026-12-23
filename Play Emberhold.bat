@echo off
setlocal
rem Starts Emberhold. It needs Godot 4.8 (standard version, Windows 64-bit), in any one of these places:
rem   1. the "godot" folder next to this file   2. a path set in the GODOT variable   3. "godot" on your PATH
set "EXE="
if exist "%~dp0godot\Godot_v4.8-stable_win64.exe" set "EXE=%~dp0godot\Godot_v4.8-stable_win64.exe"
if not defined EXE if defined GODOT if exist "%GODOT%" set "EXE=%GODOT%"
if not defined EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined EXE set "EXE=%%G"
if not defined EXE (
  echo Godot 4.8 was not found.
  echo.
  echo Download "Godot Engine 4.8" for Windows from https://godotengine.org/download/archive/
  echo and unzip it into a folder called "godot" next to this file. Then run this again.
  echo.
  pause
  exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" (
  echo First start: preparing the project. This takes a moment and happens once.
  call "%EXE%" --headless --path "%~dp0game" --import >nul 2>&1
)
start "" "%EXE%" --path "%~dp0game"
