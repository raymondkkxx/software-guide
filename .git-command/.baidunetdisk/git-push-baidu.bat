@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Baidu Netdisk (CloudDrive2) Local Commit and Mirror Tool
chcp 65001 >nul 2>&1

:: Default Baidu Netdisk mirror root (CloudDrive2 mount)
set "DEFAULT_BAIDU_ROOT=D:\.git-repos"

:: 1. Resolve Default Path and Project Name
:: Handles:
::   <proj>\.git-command\git-push-baidu.bat             -> <proj> (1 level up)
::   <proj>\.git-command\<sub>\git-push-baidu.bat       -> <proj> (2 levels up)
::   <proj>\git-push-baidu.bat (if .git-command exists) -> <proj>
::   Fallback (matching git-push.bat)                   -> 2 levels up
for %%I in ("%~dp0.") do set "SCRIPT_DIR_NAME=%%~nxI"
for %%I in ("%~dp0..") do set "PARENT1_NAME=%%~nxI"

if /i "!SCRIPT_DIR_NAME!"==".git-command" (
    for %%I in ("%~dp0..") do (
        set "DEFAULT_DIR=%%~fI"
        set "DEFAULT_PROJ=%%~nxI"
    )
) else if /i "!PARENT1_NAME!"==".git-command" (
    for %%I in ("%~dp0..\..") do (
        set "DEFAULT_DIR=%%~fI"
        set "DEFAULT_PROJ=%%~nxI"
    )
) else if exist "%~dp0.git-command" (
    for %%I in ("%~dp0.") do (
        set "DEFAULT_DIR=%%~fI"
        set "DEFAULT_PROJ=%%~nxI"
    )
) else (
    for %%I in ("%~dp0..\..") do (
        set "DEFAULT_DIR=%%~fI"
        set "DEFAULT_PROJ=%%~nxI"
    )
)

echo ======================================================
echo     Baidu Netdisk Git Commit + Exact Mirror Tool
echo ======================================================
echo.

:: 2. Verify Git and Robocopy
where git >nul 2>&1
if errorlevel 1 goto :ERR_NO_GIT
where robocopy >nul 2>&1
if errorlevel 1 goto :ERR_NO_ROBOCOPY

:: 3. Workspace Configuration
echo [1/6] Workspace Configuration
echo Script Location   : %~dp0
echo Default Directory : !DEFAULT_DIR!
set "TARGET_DIR="
set /p "TARGET_DIR=Enter base directory path [Press ENTER for default]: "
if defined TARGET_DIR set "TARGET_DIR=!TARGET_DIR:"=!"
if not defined TARGET_DIR set "TARGET_DIR=!DEFAULT_DIR!"
if "!TARGET_DIR:~-1!"=="\" if not "!TARGET_DIR:~1!"==":\" set "TARGET_DIR=!TARGET_DIR:~0,-1!"

echo Default Project   : !DEFAULT_PROJ!
set "TARGET_PROJ="
set /p "TARGET_PROJ=Enter project folder name [Press ENTER for default]: "
if defined TARGET_PROJ set "TARGET_PROJ=!TARGET_PROJ:"=!"
if not defined TARGET_PROJ set "TARGET_PROJ=!DEFAULT_PROJ!"

:: Smart Path Resolution (Avoid duplicate project folder nesting)
if "!TARGET_DIR:~-1!"=="\" (
    set "FULL_PATH=!TARGET_DIR!!TARGET_PROJ!"
) else (
    set "FULL_PATH=!TARGET_DIR!\!TARGET_PROJ!"
)
if exist "!FULL_PATH!" goto :PATH_OK

for %%P in ("!TARGET_DIR!") do set "CUR_FOLDER=%%~nxP"
if /i "!CUR_FOLDER!"=="!TARGET_PROJ!" set "FULL_PATH=!TARGET_DIR!"
if exist "!TARGET_DIR!\.git" set "FULL_PATH=!TARGET_DIR!"

:PATH_OK
if "!FULL_PATH:~-1!"=="\" if not "!FULL_PATH:~1!"==":\" set "FULL_PATH=!FULL_PATH:~0,-1!"
if not exist "!FULL_PATH!" goto :ERR_NO_DIR

cd /d "!FULL_PATH!" 2>nul
if errorlevel 1 goto :ERR_ACCESS_DIR

:: Normalize FULL_PATH to exact canonical path (no trailing backslash)
for %%F in (".") do (
    set "FULL_PATH=%%~fF"
    set "TARGET_PROJ=%%~nxF"
)
if "!FULL_PATH:~-1!"=="\" if not "!FULL_PATH:~1!"==":\" set "FULL_PATH=!FULL_PATH:~0,-1!"

:: Verify .git exists DIRECTLY in FULL_PATH (prevents silently using a parent repo)
if exist "!FULL_PATH!\.git" goto :CHECK_LOCAL_VALID

:: Refuse accidentally initializing a bare drive root like C:\
if "!FULL_PATH:~1!"==":\" goto :ERR_DRIVE_ROOT

:: Check whether an ancestor folder already contains a .git repo
set "PARENT_TOP="
for /f "delims=" %%T in ('git rev-parse --show-toplevel 2^>nul') do set "PARENT_TOP=%%T"

if not "!PARENT_TOP!"=="" (
    set "PARENT_TOP_WIN=!PARENT_TOP:/=\!"
    echo.
    echo [WARNING] No .git found directly in:
    echo             !FULL_PATH!
    echo           An ancestor folder IS already a Git repo:
    echo             !PARENT_TOP_WIN!
    echo.
    echo   [I] Initialize an independent .git HERE in this folder ^(Recommended^)
    echo   [P] Use the parent Git repo above
    echo   [Q] Quit
    set "REPO_CHOICE=I"
    set /p "REPO_CHOICE=Choose [I/P/Q] [Default: I]: "
    if /i "!REPO_CHOICE!"=="Q" goto :ERR_USER_CANCEL
    if /i "!REPO_CHOICE!"=="P" (
        cd /d "!PARENT_TOP_WIN!" 2>nul
        if errorlevel 1 goto :ERR_ACCESS_DIR
        for %%T in (".") do (
            set "FULL_PATH=%%~fT"
            set "TARGET_PROJ=%%~nxT"
        )
        echo   [INFO] Switched to parent repo: !FULL_PATH!
        goto :CHECK_LOCAL_VALID
    )
    goto :DO_LOCAL_INIT
)

echo.
echo [INFO] No .git folder found in: !FULL_PATH!
set "INIT_LOCAL=Y"
set /p "INIT_LOCAL=Initialize Git repository here with 'git init -b main'? [Y/N] [Default: Y]: "
if /i "!INIT_LOCAL!"=="N" goto :ERR_NOT_GIT

:DO_LOCAL_INIT
git init -b main
if errorlevel 1 (
    git init
    if errorlevel 1 goto :ERR_INIT_FAIL
    git symbolic-ref HEAD refs/heads/main >nul 2>&1
)
if not exist "!FULL_PATH!\.git" goto :ERR_INIT_FAIL
echo   [OK] Created .git folder at: !FULL_PATH!\.git ^(Hidden on Windows^)

:CHECK_LOCAL_VALID
git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 goto :ERR_NOT_GIT

git config core.quotepath false

:: Read existing origin/upstream (read-only; never modified)
set "ORIGIN_URL="
for /f "delims=" %%U in ('git remote get-url origin 2^>nul') do set "ORIGIN_URL=%%U"
set "UPSTREAM_BEFORE="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_BEFORE=%%T"
set "OLD_BAIDU_REMOTE="
for /f "delims=" %%U in ('git remote get-url baidu 2^>nul') do set "OLD_BAIDU_REMOTE=%%U"

echo.
echo Active Directory  : !FULL_PATH!
echo Local .git Path   : !FULL_PATH!\.git
if "!ORIGIN_URL!"=="" (
    echo Remote 'origin'   : ^(none - local/Baidu only^)
) else (
    echo Remote 'origin'   : !ORIGIN_URL! ^(will NOT be modified^)
)
if "!UPSTREAM_BEFORE!"=="" (
    echo Upstream Tracking : ^(none^)
) else (
    echo Upstream Tracking : !UPSTREAM_BEFORE! ^(will NOT be changed^)
)
if not "!OLD_BAIDU_REMOTE!"=="" (
    echo [NOTE] Unused old remote 'baidu' found: !OLD_BAIDU_REMOTE!
    echo        This mirror script no longer needs it ^(safe to remove with: git remote remove baidu^)
)
echo ======================================================
echo.

:: 4. Branch Detection (Informational)
echo [2/6] Branch Detection
set "LOCAL_BRANCH="
for /f "delims=" %%B in ('git branch --show-current 2^>nul') do set "LOCAL_BRANCH=%%B"
if "!LOCAL_BRANCH!"=="" (
    for /f "delims=" %%B in ('git symbolic-ref --short HEAD 2^>nul') do set "LOCAL_BRANCH=%%B"
)
if "!LOCAL_BRANCH!"=="" goto :ERR_DETACHED_HEAD
echo   Current Local Branch : !LOCAL_BRANCH!
echo.

:: 5. Baidu Mirror Folder Configuration (NO .git suffix, NO bare repo!)
echo [3/6] Baidu Netdisk Mirror Folder Configuration
set "DEFAULT_DEST=!DEFAULT_BAIDU_ROOT!\!TARGET_PROJ!"
set "SKIP_SYNC=0"
echo   Default Mirror Folder : !DEFAULT_DEST!
set "BAIDU_INPUT="
set /p "BAIDU_INPUT=Enter Baidu root or target folder [Press ENTER for default]: "
if defined BAIDU_INPUT set "BAIDU_INPUT=!BAIDU_INPUT:"=!"
if not defined BAIDU_INPUT set "BAIDU_INPUT=!DEFAULT_DEST!"

:: Normalize separators and strip trailing backslash
set "BAIDU_DEST=!BAIDU_INPUT:/=\!"
if "!BAIDU_DEST:~-1!"=="\" if not "!BAIDU_DEST:~1!"==":\" set "BAIDU_DEST=!BAIDU_DEST:~0,-1!"

:: If user entered only the root folder D:\.git-repos, auto-append project name
if /i "!BAIDU_DEST!"=="!DEFAULT_BAIDU_ROOT!" (
    set "BAIDU_DEST=!DEFAULT_BAIDU_ROOT!\!TARGET_PROJ!"
)

:: Refuse dangerous targets (drive root or identical to source folder)
if "!BAIDU_DEST:~1!"==":\" goto :ERR_BAD_DEST
if /i "!BAIDU_DEST!"=="!FULL_PATH!" goto :ERR_SAME_DIR

for %%R in ("!BAIDU_DEST!") do (
    set "BAIDU_DEST=%%~fR"
    set "BAIDU_DRIVE=%%~dR"
    set "BAIDU_PARENT=%%~dpR"
)
if "!BAIDU_DEST:~-1!"=="\" set "BAIDU_DEST=!BAIDU_DEST:~0,-1!"
if "!BAIDU_PARENT:~-1!"=="\" if not "!BAIDU_PARENT:~1!"==":\" set "BAIDU_PARENT=!BAIDU_PARENT:~0,-1!"

echo   Target Mirror Folder  : !BAIDU_DEST!

:: Check CloudDrive2 drive availability
if not exist "!BAIDU_DRIVE!\" (
    echo.
    echo   [WARNING] Drive not accessible: !BAIDU_DRIVE!\
    echo             CloudDrive2 may not be running or mounted yet.
    set "LOCAL_ONLY=Y"
    set /p "LOCAL_ONLY=Still stage and commit locally - skip sync? [Y/N] [Default: Y]: "
    if /i "!LOCAL_ONLY!"=="N" goto :ERR_NO_DRIVE
    set "SKIP_SYNC=1"
    goto :STEP_STAGE
)

:: Safety check before robocopy /MIR: warn if target has files but NO .git folder
if exist "!BAIDU_DEST!" if not exist "!BAIDU_DEST!\.git" (
    set "DEST_HAS_ITEMS=0"
    for /f "delims=" %%F in ('dir /b /a "!BAIDU_DEST!" 2^>nul') do set "DEST_HAS_ITEMS=1"
    if "!DEST_HAS_ITEMS!"=="1" (
        echo.
        echo   [WARNING] Target folder already has files and NO .git folder:
        echo             !BAIDU_DEST!
        echo             Mirror sync ^(/MIR^) will DELETE extra files inside it
        echo             that do not exist in !FULL_PATH!
        set "CONFIRM_MIR=N"
        set /p "CONFIRM_MIR=Continue mirroring into this folder? [Y/N] [Default: N]: "
        if /i not "!CONFIRM_MIR!"=="Y" goto :ERR_USER_CANCEL
    )
)

if not exist "!BAIDU_PARENT!" (
    mkdir "!BAIDU_PARENT!" 2>nul
    if errorlevel 1 goto :ERR_MKDIR_FAIL
)
echo.

:STEP_STAGE
:: 6. Stage All Changes Locally by Default
echo [4/6] Staging Local Changes...
git add -A :/
if errorlevel 1 goto :ERR_ADD_FAIL

echo ------------------ STAGED FILES ------------------
git status --short
echo --------------------------------------------------

:: 7. Commit Staged Changes as a New Local Version
echo.
echo [5/6] Commit Changes...
set "HAS_STAGED=0"
for /f "delims=" %%S in ('git diff --cached --name-only 2^>nul') do set "HAS_STAGED=1"

if "!HAS_STAGED!"=="0" (
    echo   [INFO] Working tree clean. No new changes to commit.
    if "!SKIP_SYNC!"=="1" goto :FINISH_LOCAL_ONLY
    goto :STEP_MIRROR
)

if not "!ORIGIN_URL!"=="" (
    echo   [NOTE] This commit stays on '!LOCAL_BRANCH!' and will also be
    echo          included next time you run git-push.bat for GitHub.
)

set "COMMIT_MSG="
set /p "COMMIT_MSG=Enter commit message [Press ENTER for 'Update files']: "
if defined COMMIT_MSG set "COMMIT_MSG=!COMMIT_MSG:"=!"
if not defined COMMIT_MSG set "COMMIT_MSG=Update files"

git commit -m "!COMMIT_MSG!"
if errorlevel 1 goto :ERR_COMMIT_FAIL
echo   [OK] Committed new version locally: !COMMIT_MSG!

if "!SKIP_SYNC!"=="1" goto :FINISH_LOCAL_ONLY

:STEP_MIRROR
:: 8. Exact Mirror Copy (All Files + Hidden .git Folder) to CloudDrive2
echo.
echo [6/6] Mirroring Local Folder ^(including .git^) to Baidu Netdisk...
echo   Source : !FULL_PATH!
echo   Target : !BAIDU_DEST!
echo   Mode   : robocopy /MIR /COPY:DAT /DCOPY:DA /FFT /XJ /R:2 /W:3 /MT:1
echo.

robocopy "!FULL_PATH!" "!BAIDU_DEST!" /MIR /COPY:DAT /DCOPY:DA /FFT /XJ /R:2 /W:3 /MT:1 /NP
set "RC=!errorlevel!"
if !RC! GEQ 8 goto :ERR_ROBOCOPY

set "UPSTREAM_AFTER="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_AFTER=%%T"

echo.
echo ======================================================
echo [SUCCESS] Committed locally and mirrored to Baidu Netdisk!
echo   Local Folder      : !FULL_PATH!
echo   Baidu Mirror      : !BAIDU_DEST! ^(exact copy, includes .git^)
echo   Robocopy Code     : !RC! ^(0-7 means success^)
echo   Local Branch      : !LOCAL_BRANCH!
if "!ORIGIN_URL!"=="" (
    echo   GitHub 'origin'   : ^(none^)
) else (
    echo   GitHub 'origin'   : untouched ^(!ORIGIN_URL!^)
)
if "!UPSTREAM_AFTER!"=="" (
    echo   Upstream Tracking : ^(none^)
) else (
    echo   Upstream Tracking : !UPSTREAM_AFTER!
)
echo.
echo [IMPORTANT] Open CloudDrive2 and wait until the upload queue
echo             reaches 0 before shutting down or switching PCs!
echo ======================================================
goto :FINISH

:FINISH_LOCAL_ONLY
echo.
echo ======================================================
echo [LOCAL DONE] Changes committed locally in !FULL_PATH!\.git
echo   Mirror sync was skipped because !BAIDU_DRIVE!\ was offline.
echo   Start CloudDrive2 and run this script again to sync.
echo ======================================================
goto :FINISH

:: --- Error Handlers ---

:ERR_NO_GIT
echo [ERROR] Git is not installed or not added to system PATH.
goto :SCRIPT_FAIL

:ERR_NO_ROBOCOPY
echo [ERROR] Windows robocopy tool not found.
goto :SCRIPT_FAIL

:ERR_NO_DIR
echo [ERROR] Target directory not found: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_ACCESS_DIR
echo [ERROR] Failed to access directory: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_DRIVE_ROOT
echo [ERROR] Refusing to use a drive root directly: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_BAD_DEST
echo [ERROR] Refusing to mirror directly onto a drive root: !BAIDU_DEST!
goto :SCRIPT_FAIL

:ERR_SAME_DIR
echo [ERROR] Source and target folders cannot be the same: !BAIDU_DEST!
goto :SCRIPT_FAIL

:ERR_USER_CANCEL
echo [INFO] Cancelled by user.
goto :FINISH

:ERR_NOT_GIT
echo [ERROR] The directory is not a Git repository: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_INIT_FAIL
echo [ERROR] Failed to initialize .git inside: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_DETACHED_HEAD
echo [ERROR] Detached HEAD state detected!
echo Please checkout a valid branch before running this script.
goto :SCRIPT_FAIL

:ERR_NO_DRIVE
echo [ERROR] Drive not accessible: !BAIDU_DRIVE!\
echo Please make sure CloudDrive2 is running and Baidu Netdisk is mounted.
goto :SCRIPT_FAIL

:ERR_MKDIR_FAIL
echo [ERROR] Failed to create parent directory: !BAIDU_PARENT!
echo Check CloudDrive2 permissions and mount status.
goto :SCRIPT_FAIL

:ERR_ADD_FAIL
echo [ERROR] Failed to stage files with 'git add -A :/'.
goto :SCRIPT_FAIL

:ERR_COMMIT_FAIL
echo [ERROR] Git commit failed!
echo If this is a new computer, make sure user.name and user.email are configured:
echo   git config --global user.name "Your Name"
echo   git config --global user.email "you@example.com"
goto :SCRIPT_FAIL

:ERR_ROBOCOPY
echo.
echo ======================================================
echo [FAILED] robocopy failed with exit code !RC!.
echo Troubleshooting:
echo 1. Confirm CloudDrive2 is running and !BAIDU_DRIVE!\ is writable.
echo 2. Close any editors or viewers holding files open in !FULL_PATH!.
echo 3. Check free space on the local disk used by CloudDrive2 cache.
echo 4. Check the robocopy log lines above for the specific file that failed.
echo 5. Your local commit and GitHub 'origin' were NOT harmed.
echo ======================================================
goto :SCRIPT_FAIL

:SCRIPT_FAIL
echo.
echo Execution terminated with errors.

:FINISH
echo.
pause
endlocal