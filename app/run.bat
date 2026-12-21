@echo off
setlocal

rem Development default on this machine: Intel Iris Xe is Godot device #1.
if not defined GODOT_GPU_INDEX set "GODOT_GPU_INDEX=1"

set "GODOT_EXE=%GODOT_BIN%"
if defined GODOT_EXE goto check_explicit

set "GODOT_EXE=godot.exe"
if exist "%GODOT_EXE%" goto godot_found
where "%GODOT_EXE%" >nul 2>nul
if not errorlevel 1 goto godot_found

set "GODOT_EXE=Godot_v4.8-stable_win64.exe"
if exist "%GODOT_EXE%" goto godot_found
where "%GODOT_EXE%" >nul 2>nul
if not errorlevel 1 goto godot_found

echo Godot 4.8 Standard executable not found.
echo Add the Godot folder to PATH, or set GODOT_BIN to the full executable path.
exit /b 127

:check_explicit
if exist "%GODOT_EXE%" goto godot_found
where "%GODOT_EXE%" >nul 2>nul
if not errorlevel 1 goto godot_found
echo GODOT_BIN does not point to a reachable executable: "%GODOT_EXE%"
exit /b 127

:godot_found
rem The .godot\ import cache is git-ignored, so a fresh clone (or a pull that
rem adds/changes assets) has no imported .ctex files, and launching the game
rem on its own does not create them. This used to only check for one atlas
rem .ctex as a sentinel, so a partial/stale import slipped through and the
rem boot logos failed to load. Refresh the import incrementally before every
rem launch instead; Godot skips files that are already up to date.
echo Importing project assets (incremental^)...
"%GODOT_EXE%" --headless --path "%~dp0." --editor --quit
if errorlevel 1 exit /b 1

"%GODOT_EXE%" --gpu-index "%GODOT_GPU_INDEX%" --path "%~dp0." %*
exit /b %errorlevel%
