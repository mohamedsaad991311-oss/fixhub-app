@echo off
chcp 65001 >nul
cd /d E:\fixhub_app
echo ========================================
echo    TAKKA Auto Release Builder
echo ========================================
echo.
:ask_ver
set VER=
set /p VER=Enter new version (example: 1.0.9):
set VER=%VER: =%
if "%VER%"=="" (
    echo ERROR: Version cannot be empty! Please try again.
    goto ask_ver
)
echo.
echo [0/5] Updating version in pubspec.yaml to %VER%...
powershell -NoProfile -Command "(Get-Content pubspec.yaml) -replace '^version:\s*.*', 'version: %VER%+1' | Set-Content pubspec.yaml"
if errorlevel 1 (echo ERROR: Failed to update pubspec.yaml & pause & exit /b 1)
echo.
echo [1/5] Committing and pushing changes to GitHub...
git add -A
git commit -m "chore: release v%VER%"
git push
echo.
echo [2/5] Building Android APK...
call flutter build apk --release
if errorlevel 1 (echo ERROR: Android build failed & pause & exit /b 1)
echo.
echo [3/5] Building Windows Release...
call flutter build windows --release
if errorlevel 1 (echo ERROR: Windows build failed & pause & exit /b 1)
echo.
echo [4/5] Compiling Inno Setup...
"C:\Users\ElForQan\AppData\Local\Programs\Inno Setup 6\ISCC.exe" takka_setup.iss
if errorlevel 1 (echo ERROR: Inno Setup failed & pause & exit /b 1)
echo.
echo [5/5] Uploading Release v%VER% to GitHub...
gh release create "v%VER%" "Output\TAKKA-Setup.exe" "build\app\outputs\flutter-apk\app-release.apk" --title "TAKKA v%VER%" --notes "TAKKA v%VER% Update"
if errorlevel 1 (echo ERROR: GitHub upload failed & pause & exit /b 1)
echo.
echo ========================================
echo  DONE! Release v%VER% is live on GitHub
echo ========================================
pause