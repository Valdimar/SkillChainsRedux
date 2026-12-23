@echo off
rem Builds libs\_skillchainsredux.dll with MSYS2's 32-bit MinGW (pacman -S mingw-w64-i686-gcc).
rem Unload the addon first (//lua unload skillchainsredux): the game locks a loaded DLL.
if "%MSYS2_ROOT%"=="" set MSYS2_ROOT=C:\msys64
set PATH=%MSYS2_ROOT%\mingw32\bin;%MSYS2_ROOT%\usr\bin;%PATH%
set NUI_GXX=g++
"%MSYS2_ROOT%\usr\bin\sh.exe" "%~dp0build.sh"
pause
