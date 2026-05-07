@echo off
REM GreatRA install script — Windows

set SKILL_DIR=%USERPROFILE%\.claude\plugins\skills\greatra
set SKILL_FILE=greatra.md

if not exist "%SKILL_FILE%" (
    echo Error: %SKILL_FILE% not found.
    echo Run this script from the GreatRA repo directory.
    exit /b 1
)

if not exist "%SKILL_DIR%" mkdir "%SKILL_DIR%"
copy /Y "%SKILL_FILE%" "%SKILL_DIR%\greatra.md" >nul

echo.
echo [OK] GreatRA installed to %SKILL_DIR%
echo.
echo Next steps:
echo   1. Start Claude Code in any project directory
echo   2. Type: /greatra
echo   3. Complete the one-time onboarding (takes ~1 minute)
echo.
echo See README.md for prerequisites and usage details.
