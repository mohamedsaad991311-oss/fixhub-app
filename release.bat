@echo off
chcp 65001 >nul
cd /d E:\fixhub_app

echo ========================================
echo    TAKKA - Auto Release Tool
echo ========================================
echo.

for /f "tokens=2 delims=: " %%a in ('findstr /b "version:" pubspec.yaml') do set CUR_VER=%%a
echo Current version: %CUR_VER%

for /f "tokens=1-4 delims=.+" %%a in ("%CUR_VER%") do (
    set MAJOR=%%a
    set MINOR=%%b
    set PATCH=%%c
    set BUILD=%%d
)

set /a NEW_PATCH=PATCH+1
set /a NEW_BUILD=BUILD+1
set NEW_VER=%MAJOR%.%MINOR%.%NEW_PATCH%

echo New version:     %NEW_VER%+%NEW_BUILD%
echo.

set /p MSG="Enter commit message (optional - press Enter for default): "
if "%MSG%"=="" set MSG=chore: release v%NEW_VER%

echo.
echo [1/4] Updating pubspec.yaml to %NEW_VER%+%NEW_BUILD% ...
powershell -Command "(Get-Content pubspec.yaml) -replace '^version:\s*.*', 'version: %NEW_VER%+%NEW_BUILD%' | Set-Content pubspec.yaml"

echo [2/4] Committing changes to main ...
git checkout main
git add .
git commit -m "%MSG%"

echo [3/4] Pushing main to GitHub ...
git push origin main

echo [4/4] Creating and pushing tag v%NEW_VER% ...
git tag -f v%NEW_VER%
git push -f origin v%NEW_VER%

echo.
echo ========================================
echo Done! GitHub Actions is building v%NEW_VER%
echo https://github.com/mohamedsaad991311-oss/fixhub-app/actions
echo ========================================
pause