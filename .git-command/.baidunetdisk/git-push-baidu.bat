@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Baidu Netdisk (CloudDrive2) One-Click Git Push Tool
chcp 65001 >nul 2>&1

:: Default Baidu bare repo root (CloudDrive2 mount)
set "DEFAULT_BAIDU_ROOT=D:\.git-repos"
set "BAIDU_REMOTE_NAME=baidu"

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
echo       Baidu Netdisk (CloudDrive2) Git Push Tool
echo ======================================================
echo.

:: 2. Verify Git Installation
where git >nul 2>&1
if errorlevel 1 goto :ERR_NO_GIT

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

:: Normalize FULL_PATH to exact canonical path
for %%F in (".") do set "FULL_PATH=%%~fF"
if "!FULL_PATH:~-1!"=="\" if not "!FULL_PATH:~1!"==":\" set "FULL_PATH=!FULL_PATH:~0,-1!"

:: Verify .git exists DIRECTLY in FULL_PATH (prevents silently using a parent repo!)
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

:: Read existing remotes and upstream tracking info (Read-only for origin)
set "ORIGIN_URL="
for /f "delims=" %%U in ('git remote get-url origin 2^>nul') do set "ORIGIN_URL=%%U"
set "EXISTING_BAIDU="
for /f "delims=" %%U in ('git remote get-url !BAIDU_REMOTE_NAME! 2^>nul') do set "EXISTING_BAIDU=%%U"
set "UPSTREAM_BEFORE="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_BEFORE=%%T"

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
echo ======================================================
echo.

:: 4. Automatic Branch Detection
echo [2/6] Branch Detection
set "LOCAL_BRANCH="
for /f "delims=" %%B in ('git branch --show-current 2^>nul') do set "LOCAL_BRANCH=%%B"
if "!LOCAL_BRANCH!"=="" (
    for /f "delims=" %%B in ('git symbolic-ref --short HEAD 2^>nul') do set "LOCAL_BRANCH=%%B"
)
if "!LOCAL_BRANCH!"=="" goto :ERR_DETACHED_HEAD

set "TARGET_BRANCH=!LOCAL_BRANCH!"
echo   Current Local Branch : !LOCAL_BRANCH!
echo   Target Baidu Branch  : !BAIDU_REMOTE_NAME!/!TARGET_BRANCH!
echo.

:: 5. Configure Independent Baidu Remote & Bare Repository
echo [3/6] Baidu Netdisk Remote Configuration
set "SKIP_PUSH=0"
set "BAIDU_INPUT="
if "!EXISTING_BAIDU!"=="" goto :PROMPT_NEW_BAIDU

echo   Existing '!BAIDU_REMOTE_NAME!' remote : !EXISTING_BAIDU!
set /p "BAIDU_INPUT=Press ENTER to keep, or enter new root/.git path: "
if defined BAIDU_INPUT set "BAIDU_INPUT=!BAIDU_INPUT:"=!"
if not defined BAIDU_INPUT (
    set "BAIDU_REPO_GIT=!EXISTING_BAIDU:\=/!"
    goto :REMOTE_URL_DECIDED
)
goto :PARSE_BAIDU_INPUT

:PROMPT_NEW_BAIDU
echo   Default Baidu Root : !DEFAULT_BAIDU_ROOT!
echo   Default Bare Repo  : !DEFAULT_BAIDU_ROOT!\!TARGET_PROJ!.git
set /p "BAIDU_INPUT=Enter Baidu root or .git repo path [Press ENTER for default]: "
if defined BAIDU_INPUT set "BAIDU_INPUT=!BAIDU_INPUT:"=!"
if not defined BAIDU_INPUT set "BAIDU_INPUT=!DEFAULT_BAIDU_ROOT!"

:PARSE_BAIDU_INPUT
set "BAIDU_INPUT=!BAIDU_INPUT:\=/!"
if "!BAIDU_INPUT:~-1!"=="/" if not "!BAIDU_INPUT:~1!"==":/" set "BAIDU_INPUT=!BAIDU_INPUT:~0,-1!"
if /i "!BAIDU_INPUT:~-4!"==".git" (
    set "BAIDU_REPO_GIT=!BAIDU_INPUT!"
) else (
    if "!BAIDU_INPUT:~-1!"=="/" (
        set "BAIDU_REPO_GIT=!BAIDU_INPUT!!TARGET_PROJ!.git"
    ) else (
        set "BAIDU_REPO_GIT=!BAIDU_INPUT!/!TARGET_PROJ!.git"
    )
)

:: Confirm URL update BEFORE creating any directory or bare repo
if not "!EXISTING_BAIDU!"=="" (
    set "NORM_EXISTING=!EXISTING_BAIDU:\=/!"
    if "!NORM_EXISTING:~-1!"=="/" set "NORM_EXISTING=!NORM_EXISTING:~0,-1!"
    if /i not "!NORM_EXISTING!"=="!BAIDU_REPO_GIT!" (
        echo   [WARNING] Remote '!BAIDU_REMOTE_NAME!' currently points to: !EXISTING_BAIDU!
        echo             New path selected                        : !BAIDU_REPO_GIT!
        set "UPD_REM=N"
        set /p "UPD_REM=Update remote '!BAIDU_REMOTE_NAME!' URL? [Y/N] [Default: N]: "
        if /i not "!UPD_REM!"=="Y" (
            set "BAIDU_REPO_GIT=!NORM_EXISTING!"
            echo   [INFO] Kept existing remote '!BAIDU_REMOTE_NAME!' URL.
        )
    )
)

:REMOTE_URL_DECIDED
if "!BAIDU_REPO_GIT:~-1!"=="/" set "BAIDU_REPO_GIT=!BAIDU_REPO_GIT:~0,-1!"

:: Convert to local filesystem path (strip optional file:/// prefix for disk checks and git -C)
set "BAIDU_REPO_FS=!BAIDU_REPO_GIT!"
if /i "!BAIDU_REPO_FS:~0,8!"=="file:///" set "BAIDU_REPO_FS=!BAIDU_REPO_FS:~8!"
set "BAIDU_REPO_WIN=!BAIDU_REPO_FS:/=\!"

:: Verify CloudDrive2 drive is mounted
for %%R in ("!BAIDU_REPO_WIN!") do (
    set "BAIDU_DRIVE=%%~dR"
    set "BAIDU_PARENT=%%~dpR"
)
if not exist "!BAIDU_DRIVE!\" (
    echo.
    echo   [WARNING] Drive not accessible: !BAIDU_DRIVE!\
    echo             CloudDrive2 may not be running or mounted yet.
    set "LOCAL_ONLY=Y"
    set /p "LOCAL_ONLY=Still stage and commit locally - skip push? [Y/N] [Default: Y]: "
    if /i "!LOCAL_ONLY!"=="N" goto :ERR_NO_DRIVE
    set "SKIP_PUSH=1"
    goto :STEP_STAGE
)

if "!BAIDU_PARENT:~-1!"=="\" if not "!BAIDU_PARENT:~1!"==":\" set "BAIDU_PARENT=!BAIDU_PARENT:~0,-1!"

if not exist "!BAIDU_PARENT!" (
    mkdir "!BAIDU_PARENT!" 2>nul
    if errorlevel 1 goto :ERR_MKDIR_FAIL
)

:: Check if bare repo exists or needs initialization
set "NEED_INIT_BARE=0"
if not exist "!BAIDU_REPO_WIN!" goto :SET_NEED_BARE
if exist "!BAIDU_REPO_WIN!\HEAD" goto :BARE_EXISTS

set "DIR_HAS_ITEMS=0"
for /f "delims=" %%F in ('dir /b /a "!BAIDU_REPO_WIN!" 2^>nul') do set "DIR_HAS_ITEMS=1"
if "!DIR_HAS_ITEMS!"=="0" goto :SET_NEED_BARE
goto :ERR_INVALID_BARE

:SET_NEED_BARE
set "NEED_INIT_BARE=1"

:BARE_EXISTS
if "!NEED_INIT_BARE!"=="1" (
    echo   [INFO] Initializing bare repository: !BAIDU_REPO_WIN!
    git init --bare "!BAIDU_REPO_FS!"
    if errorlevel 1 goto :ERR_BARE_INIT
    git -C "!BAIDU_REPO_FS!" symbolic-ref HEAD "refs/heads/!TARGET_BRANCH!" >nul 2>&1
)

:: Apply CloudDrive2-friendly settings ONLY to the bare repo on D:, avoiding redundant writes
set "TMP_CFG="
for /f "delims=" %%C in ('git -C "!BAIDU_REPO_FS!" config --get receive.unpackLimit 2^>nul') do set "TMP_CFG=%%C"
if not "!TMP_CFG!"=="1" git -C "!BAIDU_REPO_FS!" config receive.unpackLimit 1

set "TMP_CFG="
for /f "delims=" %%C in ('git -C "!BAIDU_REPO_FS!" config --get receive.autogc 2^>nul') do set "TMP_CFG=%%C"
if /i not "!TMP_CFG!"=="false" git -C "!BAIDU_REPO_FS!" config receive.autogc false

set "TMP_CFG="
for /f "delims=" %%C in ('git -C "!BAIDU_REPO_FS!" config --get gc.auto 2^>nul') do set "TMP_CFG=%%C"
if not "!TMP_CFG!"=="0" git -C "!BAIDU_REPO_FS!" config gc.auto 0

:: Register or update 'baidu' remote without ever touching 'origin'
if "!EXISTING_BAIDU!"=="" (
    git remote add !BAIDU_REMOTE_NAME! "!BAIDU_REPO_GIT!"
    if errorlevel 1 goto :ERR_REMOTE_FAIL
    echo   [OK] Added remote '!BAIDU_REMOTE_NAME!' -^> !BAIDU_REPO_GIT!
) else (
    set "NORM_EXISTING=!EXISTING_BAIDU:\=/!"
    if "!NORM_EXISTING:~-1!"=="/" set "NORM_EXISTING=!NORM_EXISTING:~0,-1!"
    if /i not "!NORM_EXISTING!"=="!BAIDU_REPO_GIT!" (
        git remote set-url !BAIDU_REMOTE_NAME! "!BAIDU_REPO_GIT!"
        if errorlevel 1 goto :ERR_REMOTE_FAIL
        echo   [OK] Updated remote '!BAIDU_REMOTE_NAME!' -^> !BAIDU_REPO_GIT!
    ) else (
        echo   [OK] Remote '!BAIDU_REMOTE_NAME!' ready: !BAIDU_REPO_GIT!
    )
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
    echo   [INFO] No new staged changes to commit.
    if "!SKIP_PUSH!"=="1" goto :FINISH_LOCAL_ONLY
    git rev-parse --verify HEAD >nul 2>&1
    if errorlevel 1 goto :ERR_NO_COMMITS
    goto :STEP_PUSH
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

if "!SKIP_PUSH!"=="1" goto :FINISH_LOCAL_ONLY

:STEP_PUSH
:: 8. Push to Baidu Remote WITHOUT -u (Preserves GitHub 'origin' upstream tracking!)
echo.
echo [6/6] Pushing to !BAIDU_REMOTE_NAME!/!TARGET_BRANCH!...
echo   Pushing: !LOCAL_BRANCH! -^> !BAIDU_REMOTE_NAME!/!TARGET_BRANCH! ^(without changing upstream^)
git push !BAIDU_REMOTE_NAME! "!LOCAL_BRANCH!:!TARGET_BRANCH!"
if errorlevel 1 goto :ERR_PUSH_FAIL

set "UPSTREAM_AFTER="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_AFTER=%%T"

echo.
echo ======================================================
echo [SUCCESS] Committed locally and pushed to Baidu repo!
echo   Local Repo (.git) : !FULL_PATH!\.git
echo   Local Branch      : !LOCAL_BRANCH!
echo   Baidu Bare Repo   : !BAIDU_REMOTE_NAME!/!TARGET_BRANCH! ^(!BAIDU_REPO_GIT!^)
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
echo [NOTE] The Baidu folder above is a BARE repo ^(HEAD, objects, refs^),
echo        so it does NOT contain a nested .git folder.
echo [IMPORTANT] Open CloudDrive2 and wait until the upload queue
echo             reaches 0 before shutting down or switching PCs!
echo ======================================================
goto :FINISH

:FINISH_LOCAL_ONLY
echo.
echo ======================================================
echo [LOCAL DONE] Changes committed locally in !FULL_PATH!\.git
echo   Push to '!BAIDU_REMOTE_NAME!' was skipped because !BAIDU_DRIVE!\ was offline.
echo   Start CloudDrive2 and run this script again to push.
echo ======================================================
goto :FINISH

:: --- Error Handlers ---

:ERR_NO_GIT
echo [ERROR] Git is not installed or not added to system PATH.
goto :SCRIPT_FAIL

:ERR_NO_DIR
echo [ERROR] Target directory not found: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_ACCESS_DIR
echo [ERROR] Failed to access directory: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_DRIVE_ROOT
echo [ERROR] Refusing to initialize a Git repo directly on a drive root: !FULL_PATH!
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
echo [ERROR] Failed to create directory: !BAIDU_PARENT!
echo Check CloudDrive2 permissions and mount status.
goto :SCRIPT_FAIL

:ERR_INVALID_BARE
echo [ERROR] Target directory exists, is not empty, and is not a bare Git repo:
echo         !BAIDU_REPO_WIN!
echo Choose an empty folder or a different .git path to avoid overwriting files.
goto :SCRIPT_FAIL

:ERR_BARE_INIT
echo [ERROR] Failed to initialize bare repository: !BAIDU_REPO_FS!
goto :SCRIPT_FAIL

:ERR_REMOTE_FAIL
echo [ERROR] Failed to add or update remote '!BAIDU_REMOTE_NAME!'.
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

:ERR_NO_COMMITS
echo [ERROR] This repository has no commits yet, so there is nothing to push.
goto :SCRIPT_FAIL

:ERR_PUSH_FAIL
echo.
echo ======================================================
echo [FAILED] Push to '!BAIDU_REMOTE_NAME!' failed! Troubleshooting:
echo 1. Confirm CloudDrive2 is running and !BAIDU_DRIVE!\ is writable.
echo 2. Check free space on the local disk used by CloudDrive2 cache.
echo 3. If rejected as non-fast-forward, another PC pushed newer commits
echo    to Baidu. Wait for CloudDrive2 sync, inspect with:
echo      git fetch !BAIDU_REMOTE_NAME!
echo      git log --oneline --graph --all -n 15
echo    Merge only if intended: git pull !BAIDU_REMOTE_NAME! !TARGET_BRANCH! --no-rebase
echo 4. Your GitHub 'origin' remote was NOT modified.
echo ======================================================
goto :SCRIPT_FAIL

:SCRIPT_FAIL
echo.
echo Execution terminated with errors.

:FINISH
echo.
pause
endlocal