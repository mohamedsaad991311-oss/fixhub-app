@echo off
chcp 65001 >nul
cd /d E:\fixhub_app
echo ========================================
echo    TAKKA Auto Release Builder
echo ========================================
echo.
:ask_ver
set VER=
set /p VER=Enter new version (example: 1.0.4): 
set VER=%VER: =%
if "%VER%"=="" (
    echo ERROR: Version cannot be empty! Please try again.
    goto ask_ver
)
echo.
set /p NOTES=Enter release notes (or press Enter): 
if "TAKKA Update"=="" set NOTES=TAKKA Update
echo.
echo [0/4] Pushing pubspec.yaml to GitHub...
git add pubspec.yaml
git commit -m "chore: release v%VER%"
git push
echo.
echo [1/4] Building Android APK...
call flutter build apk --release
if errorlevel 1 (echo ERROR: Android build failed & pause & exit /b 1)
echo.
echo [2/4] Building Windows Release...
call flutter build windows --release
if errorlevel 1 (echo ERROR: Windows build failed & pause & exit /b 1)
echo.
echo [3/4] Compiling Inno Setup...
"C:\Users\ElForQan\AppData\Local\Programs\Inno Setup 6\ISCC.exe" takka_setup.iss
if errorlevel 1 (echo ERROR: Inno Setup failed & pause & exit /b 1)
echo.
echo [4/4] Uploading Release v%VER% to GitHub...
gh release create "v%VER%" "Output\TAKKA-Setup.exe" "build\app\outputs\flutter-apk\app-release.apk" --title "TAKKA v%VER%" --notes "TAKKA Update"
if errorlevel 1 (echo ERROR: GitHub upload failed & pause & exit /b 1)
echo.
git checkout -- Output/TAKKA-Setup.exe >nul 2>&1
echo ========================================
echo  DONE! Release v%VER% is live on GitHub
echo ========================================
pause
