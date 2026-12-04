@echo off
setlocal enabledelayedexpansion
set "CURRENT_VERSION=__VERSION__"
if "%CURRENT_VERSION%"=="__VERSION__" set "CURRENT_VERSION=dev"
title LTAC %CURRENT_VERSION%
color 0B

net session >nul 2>&1
if %errorlevel% neq 0 (
    color 0C
    echo.
    echo [ERROR] Administrator privileges required.
    echo Run this script as administrator.
    echo.
    pause >nul
    exit /b 1
)

set "REPO_OWNER=bxiefr"
set "REPO_NAME=LTAC"
set "SERVER_LIST_URL=https://raw.githubusercontent.com/bxiefr/LTAC/main/kms-servers.txt"
set "SERVER_CACHE=%TEMP%\ltac_servers.txt"
set "ACTIVE_SERVER="
set "SERVER_COUNT=0"

call :LOAD_SERVERS

:MENU
color 0B
cls
echo.
echo   ==========================================
echo         LTAC %CURRENT_VERSION% by scropool
echo   ==========================================
echo   Active KMS Server : !ACTIVE_SERVER!
echo   Loaded Servers    : !SERVER_COUNT!
echo   ------------------------------------------
echo   [1] Activate
echo   [2] Activation Status
echo   [3] Delete Current KMS Product Key
echo   [4] Change KMS Server (List + Custom)
echo   [5] Test KMS Server (Ping + TCP 1688)
echo   [6] Reload Server List from GitHub
echo   [7] Check for Updates
echo   [8] Exit
echo   ==========================================
echo.
set /p "CHOICE=Choice (1-8): "

if "%CHOICE%"=="1" goto ACTIVATE
if "%CHOICE%"=="2" goto STATUS
if "%CHOICE%"=="3" goto DEL_KEY
if "%CHOICE%"=="4" goto CHANGE_SERVER
if "%CHOICE%"=="5" goto TEST_SERVER
if "%CHOICE%"=="6" goto RELOAD_SERVERS
if "%CHOICE%"=="7" goto CHECK_UPDATE
if "%CHOICE%"=="8" exit /b 0

echo.
echo Invalid choice.
pause >nul
goto MENU

:LOAD_SERVERS
set "SERVER_COUNT=0"
if exist "%SERVER_CACHE%" del /q "%SERVER_CACHE%" >nul 2>&1

curl -fsSL "%SERVER_LIST_URL%" -o "%SERVER_CACHE%" >nul 2>&1
if %errorlevel% equ 0 (
    for /f "usebackq tokens=* delims=" %%S in ("%SERVER_CACHE%") do (
        set "LINE=%%S"
        set "LINE=!LINE: =!"
        if not "!LINE!"=="" (
            set /a SERVER_COUNT+=1
            set "SRV_!SERVER_COUNT!=!LINE!"
        )
    )
)

if !SERVER_COUNT! equ 0 (
    set "SERVER_COUNT=3"
    set "SRV_1=kms.digiboy.ir"
    set "SRV_2=kms.lotro.cc"
    set "SRV_3=kms8.MSGuides.com"
)

if "!ACTIVE_SERVER!"=="" (
    set "ACTIVE_SERVER=!SRV_1!"
)
goto :EOF

:RELOAD_SERVERS
cls
echo.
echo Fetching KMS server list from GitHub...
set "ACTIVE_SERVER="
call :LOAD_SERVERS
echo Loaded !SERVER_COUNT! servers. Active server: !ACTIVE_SERVER!
echo.
pause >nul
goto MENU

:ACTIVATE
cls
echo.
echo Preparing activation...
set "KEYS=M7XTQ-FN8P6-TTKYV-9D4CC-J462D WNMTR-4C88C-JK8YV-HQ7T2-76DF9 DCPHK-NFMTC-H88MJ-PFHPY-QJ4BJ"
set "KEY_SET=0"

for %%K in (%KEYS%) do (
    if !KEY_SET! equ 0 (
        echo Trying key %%K...
        cscript //nologo "%windir%\system32\slmgr.vbs" /ipk %%K >nul 2>&1
        if !errorlevel! equ 0 (
            echo Key %%K set successfully.
            set "KEY_SET=1"
        )
    )
)

if !KEY_SET! equ 0 (
    echo.
    echo Failed to install product key.
    pause >nul
    goto MENU
)

set "ACTIVATED=0"

for /L %%I in (1,1,!SERVER_COUNT!) do (
    if !ACTIVATED! equ 0 (
        set "TRY_SRV=!SRV_%%I!"
        if "%%I"=="1" if not "!ACTIVE_SERVER!"=="" set "TRY_SRV=!ACTIVE_SERVER!"
        echo Trying KMS server: !TRY_SRV!
        cscript //nologo "%windir%\system32\slmgr.vbs" /skms "!TRY_SRV!" >nul 2>&1
        if !errorlevel! equ 0 (
            cscript //nologo "%windir%\system32\slmgr.vbs" /ato >nul 2>&1
            if !errorlevel! equ 0 (
                set "ACTIVE_SERVER=!TRY_SRV!"
                set "ACTIVATED=1"
            )
        )
    )
)

if !ACTIVATED! equ 1 (
    echo.
    echo Activation completed via !ACTIVE_SERVER!.
) else (
    echo.
    echo Activation failed across all configured KMS servers.
)

echo.
pause >nul
goto MENU

:STATUS
cls
echo.
cscript //nologo "%windir%\system32\slmgr.vbs" /dlv
echo.
pause >nul
goto MENU

:DEL_KEY
cls
echo.
cscript //nologo "%windir%\system32\slmgr.vbs" /upk
if %errorlevel% neq 0 (
    echo.
    echo Failed to remove key.
) else (
    echo.
    echo Current product key deleted.
)
echo.
pause >nul
goto MENU

:CHANGE_SERVER
cls
echo.
echo   Select KMS Server
echo   ----------------
for /L %%I in (1,1,!SERVER_COUNT!) do (
    echo   [%%I] !SRV_%%I!
)
set /a CUSTOM_IDX=SERVER_COUNT+1
echo   [!CUSTOM_IDX!] Custom server address
echo.
set /p "SRV_SEL=Choice (1-!CUSTOM_IDX!): "

if "!SRV_SEL!"=="!CUSTOM_IDX!" (
    set /p "CUSTOM_ADDR=Enter KMS server: "
    if not "!CUSTOM_ADDR!"=="" (
        set "ACTIVE_SERVER=!CUSTOM_ADDR!"
        echo.
        echo Active KMS server set to !ACTIVE_SERVER!.
        pause >nul
        goto MENU
    )
)

for /L %%I in (1,1,!SERVER_COUNT!) do (
    if "!SRV_SEL!"=="%%I" (
        set "ACTIVE_SERVER=!SRV_%%I!"
        echo.
        echo Active KMS server set to !ACTIVE_SERVER!.
        pause >nul
        goto MENU
    )
)

echo.
echo Invalid selection.
pause >nul
goto CHANGE_SERVER

:TEST_SERVER
cls
echo.
set /p "TARGET_SRV=Server to test [!ACTIVE_SERVER!]: "
if "!TARGET_SRV!"=="" set "TARGET_SRV=!ACTIVE_SERVER!"

echo.
echo Pinging !TARGET_SRV!...
ping -n 2 "!TARGET_SRV!" >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Ping reachable.
) else (
    echo [WARN] Ping unreachable or blocked.
)

echo Testing TCP 1688 on !TARGET_SRV!...
powershell -NoProfile -Command "$c = New-Object System.Net.Sockets.TcpClient; $r = $c.BeginConnect('!TARGET_SRV!', 1688, $null, $null); if ($r.AsyncWaitHandle.WaitOne(3000, $false)) { try { $c.EndConnect($r); Write-Output '[OK] TCP 1688 open.' } catch { Write-Output '[FAIL] TCP 1688 refused.' } } else { Write-Output '[FAIL] TCP 1688 timeout.' }; $c.Close()"

echo.
pause >nul
goto MENU

:CHECK_UPDATE
cls
echo.
echo Checking GitHub releases...
set "REL_JSON=%TEMP%\ltac_latest.json"
if exist "%REL_JSON%" del /q "%REL_JSON%" >nul 2>&1

curl -fsSL "https://api.github.com/repos/bxiefr/LTAC/releases/latest" -o "%REL_JSON%" >nul 2>&1
if %errorlevel% neq 0 (
    echo Failed to reach GitHub API.
    if exist "%REL_JSON%" del /q "%REL_JSON%" >nul 2>&1
    pause >nul
    goto MENU
)

set "LATEST_TAG="
for /f "usebackq tokens=2 delims=:, " %%T in (`findstr /i "\"tag_name\"" "%REL_JSON%"`) do (
    set "LATEST_TAG=%%~T"
)

if exist "%REL_JSON%" del /q "%REL_JSON%" >nul 2>&1

if "!LATEST_TAG!"=="" (
    echo Could not parse release tag.
    pause >nul
    goto MENU
)

echo Current : %CURRENT_VERSION%
echo Latest  : !LATEST_TAG!

if /i not "!LATEST_TAG!"=="%CURRENT_VERSION%" (
    echo Update available: https://github.com/bxiefr/LTAC/releases/latest
) else (
    echo You are on the latest version.
)

echo.
pause >nul
goto MENU
