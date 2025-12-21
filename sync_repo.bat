@echo off
setlocal enabledelayedexpansion

set "LOG_FILE=log.md"

echo ========================================================
echo  Syncing files to GitHub...
echo  Source: %~dp0
echo ========================================================

:: 1. Find empty folders and create .gitkeep
for /r %%d in (.) do (
    pushd "%%d"
    dir /b /a >nul 2>nul
    if errorlevel 1 (
        echo Found empty folder: %%d
        echo. > .gitkeep
    )
    popd
)

:: 2. Add all files (recursive)
git add .

:: 3. Check for changes (staged files)
git diff --name-only --cached > staged_files.tmp

:: If temp file is empty, skip commit but try push
for %%A in (staged_files.tmp) do if %%~zA==0 (
    echo No new local changes to commit.
    del staged_files.tmp
    goto :PUSH_STEP
)

:: 4. Initialize log file if missing
if not exist "%LOG_FILE%" (
    echo # Project Sync Log > "%LOG_FILE%"
    echo This log tracks all automatic uploads to the repository. >> "%LOG_FILE%"
)

:: 5. Write "Start of Session" Header to Log (with spacing)
echo. >> "%LOG_FILE%"
echo. >> "%LOG_FILE%"
echo --- >> "%LOG_FILE%"
echo ## 📅 Date: %DATE% >> "%LOG_FILE%"
echo **Time**: %TIME% >> "%LOG_FILE%"
echo. >> "%LOG_FILE%"
echo ### 📄 Files Synced: >> "%LOG_FILE%"

:: 6. Iterate and log files (Numbered List)
echo Logging changes...
set count=0

for /f "tokens=*" %%F in (staged_files.tmp) do (
    set "ENTRY=%%F"
    set /a count+=1
    
    if /i "!ENTRY:~-8!"==".gitkeep" (
        set "FOLDER_PATH=!ENTRY:.gitkeep=!"
        if "!FOLDER_PATH!"=="" set "FOLDER_PATH=Root .gitkeep"
        if "!FOLDER_PATH:~-1!"=="/" set "FOLDER_PATH=!FOLDER_PATH:~0,-1!"
        
        :: Wrap folder path in backticks for formatting
        if "!ENTRY!" neq "%LOG_FILE%" (
             echo !count!. **[FOLDER]** `!FOLDER_PATH!` >> "%LOG_FILE%"
        )
    ) else (
        if "!ENTRY!" neq "%LOG_FILE%" (
            echo !count!. `!ENTRY!` >> "%LOG_FILE%"
        )
    )
)
del staged_files.tmp

:: 7. Commit
git commit -m "Auto-sync: %DATE% %TIME%"

:PUSH_STEP
:: 8. Push and Check Result
echo.
echo Pushing to GitHub...
git push origin main

echo. >> "%LOG_FILE%"
if %ERRORLEVEL% EQU 0 (
    echo.
    echo --------------------------------------------------------
    echo [SUCCESS] Files synced successfully!
    echo --------------------------------------------------------
    echo **Status**: ✅ **SUCCESSFUL UPLOAD** >> "%LOG_FILE%"
) else (
    echo.
    echo --------------------------------------------------------
    echo [FAILED] Sync failed! (Error Code: %ERRORLEVEL%)
    echo Check your internet connection or GitHub credentials.
    echo --------------------------------------------------------
    echo **Status**: ❌ **UPLOAD FAILED** ^(Error Code: %ERRORLEVEL%^) >> "%LOG_FILE%"
)

echo ========================================================
echo  Done!
echo ========================================================
pause
