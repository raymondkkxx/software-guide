@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Baidu Netdisk (CloudDrive2) One-Click Git Push Tool
chcp 65001 >nul 2>&1

:: Default Baidu bare repo root (CloudDrive2 mount)
set "DEFAULT_BAIDU_ROOT=D:\.git-repos"
set "BAIDU_REMOTE_NAME=baidu"

:: 1. Resolve Default Path and Project Name (Two levels up from script, matching git-push.bat)
for %%I in ("%~dp0..\..") do (
    set "DEFAULT_DIR=%%~fI"
    set "DEFAULT_PROJ=%%~nxI"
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
if not exist "!FULL_PATH!" goto :ERR_NO_DIR

cd /d "!FULL_PATH!" 2>nul
if errorlevel 1 goto :ERR_ACCESS_DIR

:: Verify Git Workspace (Optionally initialize if not yet a Git repo)
git rev-parse --is-inside-work-tree >nul 2>&1
if not errorlevel 1 goto :GIT_OK

echo.
echo [INFO] This folder is not a Git repository yet: !FULL_PATH!
set "INIT_LOCAL=N"
set /p "INIT_LOCAL=Initialize it with 'git init -b main'? [Y/N] [Default: N]: "
if /i not "!INIT_LOCAL!"=="Y" goto :ERR_NOT_GIT
git init -b main
if errorlevel 1 goto :ERR_INIT_FAIL

:GIT_OK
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
if "!LOCAL_BRANCH!"=="" goto :ERR_DETACHED_HEAD

set "TARGET_BRANCH=!LOCAL_BRANCH!"
echo   Current Local Branch : !LOCAL_BRANCH!
echo   Target Baidu Branch  : !BAIDU_REMOTE_NAME!/!TARGET_BRANCH!
echo.

:: 5. Configure Independent Baidu Remote & Bare Repository
echo [3/6] Baidu Netdisk Remote Configuration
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
set "BAIDU_INPUT=!BAIDU_INPUT:/=\!"
if "!BAIDU_INPUT:~-1!"=="\" if not "!BAIDU_INPUT:~1!"==":\" set "BAIDU_INPUT=!BAIDU_INPUT:~0,-1!"
if /i "!BAIDU_INPUT:~-4!"==".git" (
    set "BAIDU_REPO_GIT=!BAIDU_INPUT:\=/!"
) else (
    if "!BAIDU_INPUT:~-1!"=="\" (
        set "BAIDU_REPO_GIT=!BAIDU_INPUT!!TARGET_PROJ!.git"
    ) else (
        set "BAIDU_REPO_GIT=!BAIDU_INPUT!\!TARGET_PROJ!.git"
    )
    set "BAIDU_REPO_GIT=!BAIDU_REPO_GIT:\=/!"
)

:: Strip trailing slash from target URL if present
if "!BAIDU_REPO_GIT:~-1!"=="/" set "BAIDU_REPO_GIT=!BAIDU_REPO_GIT:~0,-1!"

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
if not exist "!BAIDU_DRIVE!\" goto :ERR_NO_DRIVE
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

:: 6. Check Working Tree and Optionally Stage & Commit
echo [4/6] Working Tree Status
set "HAS_CHANGES=0"
for /f "delims=" %%S in ('git status --porcelain 2^>nul') do set "HAS_CHANGES=1"

if "!HAS_CHANGES!"=="0" (
    echo   [INFO] Working tree clean. Proceeding to push existing commits.
    goto :STEP_CHECK_HEAD
)

echo ------------------ UNCOMMITTED CHANGES ------------------
git status --short
echo ---------------------------------------------------------
if not "!ORIGIN_URL!"=="" (
    echo   [NOTE] Commits made here stay on '!LOCAL_BRANCH!' and will also be
    echo          included next time you run git-push.bat for GitHub.
)
set "DO_COMMIT=Y"
set /p "DO_COMMIT=Stage and commit these changes now? [Y/N] [Default: Y]: "
if /i "!DO_COMMIT!"=="N" (
    echo   [INFO] Skipping commit. Only previously committed history will be pushed.
    goto :STEP_CHECK_HEAD
)

echo.
echo [5/6] Staging and Committing Changes...
git add -A :/
if errorlevel 1 goto :ERR_ADD_FAIL

set "COMMIT_MSG="
set /p "COMMIT_MSG=Enter commit message [Press ENTER for 'Update files']: "
if defined COMMIT_MSG set "COMMIT_MSG=!COMMIT_MSG:"=!"
if not defined COMMIT_MSG set "COMMIT_MSG=Update files"

git commit -m "!COMMIT_MSG!"
if errorlevel 1 goto :ERR_COMMIT_FAIL
echo   [OK] Changes successfully committed.
goto :STEP_PUSH

:STEP_CHECK_HEAD
echo.
echo [5/6] Verifying Commit History...
git rev-parse --verify HEAD >nul 2>&1
if errorlevel 1 goto :ERR_NO_COMMITS
echo   [OK] Local commits verified.

:STEP_PUSH
:: 7. Push to Baidu Remote WITHOUT -u (Preserves GitHub 'origin' upstream tracking!)
echo.
echo [6/6] Pushing to !BAIDU_REMOTE_NAME!/!TARGET_BRANCH!...
echo   Pushing: !LOCAL_BRANCH! -^> !BAIDU_REMOTE_NAME!/!TARGET_BRANCH! ^(without changing upstream^)
git push !BAIDU_REMOTE_NAME! "!LOCAL_BRANCH!:!TARGET_BRANCH!"
if errorlevel 1 goto :ERR_PUSH_FAIL

set "UPSTREAM_AFTER="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_AFTER=%%T"

echo.
echo ======================================================
echo [SUCCESS] Repository pushed to Baidu Netdisk bare repo!
echo   Local Branch      : !LOCAL_BRANCH!
echo   Baidu Remote      : !BAIDU_REMOTE_NAME!/!TARGET_BRANCH! ^(!BAIDU_REPO_GIT!^)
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

:ERR_NOT_GIT
echo [ERROR] The directory is not a valid Git repository: !FULL_PATH!
goto :SCRIPT_FAIL

:ERR_INIT_FAIL
echo [ERROR] Failed to initialize local Git repository.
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
echo If this is a new computer, make sure user.name and user.email are configured.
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