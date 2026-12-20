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
rem Check the atlas import used by the overworld, not just the cache directory.
dir /b "%~dp0.godot\imported\colored-outlined-18.png-*.ctex" >nul 2>nul
if errorlevel 1 (
    echo Importing project assets...
    "%GODOT_EXE%" --headless --path "%~dp0." --editor --quit
    if errorlevel 1 exit /b 1
    dir /b "%~dp0.godot\imported\colored-outlined-18.png-*.ctex" >nul 2>nul
    if errorlevel 1 (
        echo Failed to import colored-outlined-18.png. Open project.godot in Godot Editor and check the import errors.
        exit /b 1
    )
)

"%GODOT_EXE%" --gpu-index "%GODOT_GPU_INDEX%" --path "%~dp0." %*
exit /b %errorlevel%
