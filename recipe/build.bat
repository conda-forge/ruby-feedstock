setlocal enableextensions

:: Install next to the DLLs in Library\bin. Windows searches the directory of
:: ruby.exe first, but System32 before PATH. From %PREFIX%\bin, an OpenSSL in
:: System32 would be loaded instead of ours.
CALL win32\configure.bat --prefix=%LIBRARY_PREFIX%
if %errorlevel% neq 0 exit /b %errorlevel%

nmake
if %errorlevel% neq 0 exit /b %errorlevel%

nmake install
if %errorlevel% neq 0 exit /b %errorlevel%

:: Remove mkmf.log files that may contain the prefix with mixed path separators.
:: These are build artifacts not needed at runtime, and rattler-build rejects
:: files with both forward- and backslashes in the prefix.
for /f "delims=" %%f in ('dir /s /b "%PREFIX%\mkmf.log" 2^>nul') do del /q "%%f"

:: Defaults for RubyGems, e.g. where gems are installed
for /d %%D in ("%LIBRARY_PREFIX%\lib\ruby\*.0") do (
    if not exist "%%D\rubygems\defaults" mkdir "%%D\rubygems\defaults"
    copy "%RECIPE_DIR%\operating_system.rb" "%%D\rubygems\defaults\"
    if errorlevel 1 exit /b 1
)

if not exist "%PREFIX%\etc" (
    mkdir "%PREFIX%\etc"
    if %errorlevel% neq 0 exit /b %errorlevel%
)

if not exist "%PREFIX%\share\rubygems" (
    mkdir "%PREFIX%\share\rubygems"
    if %errorlevel% neq 0 exit /b %errorlevel%
)

echo "gemhome: %PREFIX%/share/rubygems" > %PREFIX%/etc/gemrc
if %errorlevel% neq 0 exit /b %errorlevel%

setlocal EnableDelayedExpansion
:: Copy the [de]activate scripts to %PREFIX%\etc\conda\[de]activate.d.
:: This will allow them to be run on environment activation.
for %%F in (activate deactivate) DO (
    if not exist %PREFIX%\etc\conda\%%F.d mkdir %PREFIX%\etc\conda\%%F.d
    copy %RECIPE_DIR%\%%F.bat %PREFIX%\etc\conda\%%F.d\%PKG_NAME%_%%F.bat
    if %errorlevel% neq 0 exit /b %errorlevel%

    :: Copy unix shell activation scripts, needed by Windows Bash users
    copy %RECIPE_DIR%\%%F.sh %PREFIX%\etc\conda\%%F.d\%PKG_NAME%_%%F.sh
    if %errorlevel% neq 0 exit /b %errorlevel%

    :: Copy unix shell activation scripts, needed by Windows Bash users
    copy %RECIPE_DIR%\%%F.ps1 %PREFIX%\etc\conda\%%F.d\%PKG_NAME%_%%F.ps1
    if %errorlevel% neq 0 exit /b %errorlevel%
)