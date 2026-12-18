@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Baidu Netdisk (CloudDrive2) Local Commit and Smart Mirror Tool
chcp 65001 >nul 2>&1

:: ============================================================================
:: All-in-One git-push-baidu.bat (NO external .ps1 file required)
::   1. Commits local changes on C: (keeps GitHub 'origin' & upstream untouched)
::   2. Runs embedded PowerShell sync (Unicode-safe, local manifest diff,
::      delete-before-copy) to avoid CloudDrive2/Baidu overwrite duplicates
:: ============================================================================

:: Default Baidu Netdisk mirror root (CloudDrive2 mount)
set "DEFAULT_BAIDU_ROOT=D:\.git-repos"
set "EXIT_CODE=0"
set "BAT_SELF=%~f0"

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
echo   Baidu Netdisk Git Commit + Smart Mirror Tool
echo ======================================================
echo.

:: 2. Verify Git and PowerShell
where git >nul 2>&1
if errorlevel 1 goto :ERR_NO_GIT
where powershell >nul 2>&1
if errorlevel 1 goto :ERR_NO_PS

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

for %%F in (".") do (
    set "FULL_PATH=%%~fF"
    set "TARGET_PROJ=%%~nxF"
)
if "!FULL_PATH:~-1!"=="\" if not "!FULL_PATH:~1!"==":\" set "FULL_PATH=!FULL_PATH:~0,-1!"

:: Verify .git exists DIRECTLY in FULL_PATH (prevents silently using a parent repo)
if exist "!FULL_PATH!\.git" goto :CHECK_LOCAL_VALID
if "!FULL_PATH:~1!"==":\" goto :ERR_DRIVE_ROOT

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

:: 4. Branch Detection
echo [2/6] Branch Detection
set "LOCAL_BRANCH="
for /f "delims=" %%B in ('git branch --show-current 2^>nul') do set "LOCAL_BRANCH=%%B"
if "!LOCAL_BRANCH!"=="" (
    for /f "delims=" %%B in ('git symbolic-ref --short HEAD 2^>nul') do set "LOCAL_BRANCH=%%B"
)
if "!LOCAL_BRANCH!"=="" goto :ERR_DETACHED_HEAD
echo   Current Local Branch : !LOCAL_BRANCH!
echo.

:: 5. Baidu Mirror Folder Configuration (NO .git suffix, NO bare repo)
echo [3/6] Baidu Netdisk Mirror Folder Configuration
set "DEFAULT_DEST=!DEFAULT_BAIDU_ROOT!\!TARGET_PROJ!"
set "SKIP_SYNC=0"
echo   Default Mirror Folder : !DEFAULT_DEST!
set "BAIDU_INPUT="
set /p "BAIDU_INPUT=Enter Baidu root or target folder [Press ENTER for default]: "
if defined BAIDU_INPUT set "BAIDU_INPUT=!BAIDU_INPUT:"=!"
if not defined BAIDU_INPUT set "BAIDU_INPUT=!DEFAULT_DEST!"

set "BAIDU_DEST=!BAIDU_INPUT:/=\!"
if "!BAIDU_DEST:~-1!"=="\" if not "!BAIDU_DEST:~1!"==":\" set "BAIDU_DEST=!BAIDU_DEST:~0,-1!"

if /i "!BAIDU_DEST!"=="!DEFAULT_BAIDU_ROOT!" (
    set "BAIDU_DEST=!DEFAULT_BAIDU_ROOT!\!TARGET_PROJ!"
)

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

if exist "!BAIDU_DEST!" if not exist "!BAIDU_DEST!\.git" (
    set "DEST_HAS_ITEMS=0"
    for /f "delims=" %%F in ('dir /b /a "!BAIDU_DEST!" 2^>nul') do set "DEST_HAS_ITEMS=1"
    if "!DEST_HAS_ITEMS!"=="1" (
        echo.
        echo   [WARNING] Target folder already has files and NO .git folder:
        echo             !BAIDU_DEST!
        echo             Mirror sync will DELETE extra files inside it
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
:: 8. Smart Mirror via Embedded PowerShell (in-memory, zero temp files)
echo.
echo [6/6] Syncing Local Folder ^(including .git^) to Baidu Netdisk...
set "SYNC_SRC=!FULL_PATH!"
set "SYNC_DST=!BAIDU_DEST!"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $ErrorActionPreference='Stop'; $raw=[System.IO.File]::ReadAllLines($env:BAT_SELF,[System.Text.Encoding]::UTF8); $i=[Array]::IndexOf($raw,'#__EMBEDDED_PS1_START__'); if($i -lt 0){throw 'Embedded sync marker missing.'}; $sb=[scriptblock]::Create(($raw[($i+1)..($raw.Length-1)] -join [char]10)); & $sb -SourceDir $env:SYNC_SRC -DestDir $env:SYNC_DST; exit 0 } catch { Write-Host ('[ERROR] '+$_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 goto :ERR_SYNC_FAIL

set "UPSTREAM_AFTER="
for /f "delims=" %%T in ('git rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2^>nul') do set "UPSTREAM_AFTER=%%T"

echo.
echo ======================================================
echo [SUCCESS] Committed locally and synced to Baidu Netdisk!
echo   Local Folder      : !FULL_PATH!
echo   Baidu Mirror      : !BAIDU_DEST! ^(exact copy, includes .git^)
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
echo             reaches 0 BEFORE running this script again or shutting down!
echo ======================================================
goto :FINISH

:FINISH_LOCAL_ONLY
echo.
echo ======================================================
echo [LOCAL DONE] Changes committed locally in !FULL_PATH!\.git
echo   Sync was skipped because !BAIDU_DRIVE!\ was offline.
echo   Start CloudDrive2 and run this script again to sync.
echo ======================================================
goto :FINISH

:: --- Error Handlers ---

:ERR_NO_GIT
echo [ERROR] Git is not installed or not added to system PATH.
goto :SCRIPT_FAIL

:ERR_NO_PS
echo [ERROR] Windows PowerShell was not found.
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

:ERR_SYNC_FAIL
echo.
echo ======================================================
echo [FAILED] One or more files failed to sync to Baidu Netdisk.
echo Troubleshooting:
echo 1. Check the [FAILED] lines above and close any apps locking files.
echo 2. Wait until CloudDrive2 finishes uploading queued files, then re-run.
echo 3. Check free space on CloudDrive2 cache disk.
echo 4. Your local commit and GitHub 'origin' were NOT harmed.
echo ======================================================
goto :SCRIPT_FAIL

:SCRIPT_FAIL
set "EXIT_CODE=1"
echo.
echo Execution terminated with errors.

:FINISH
echo.
pause
endlocal & exit /b %EXIT_CODE%

#__EMBEDDED_PS1_START__
param(
    [Parameter(Mandatory = $true)][string]$SourceDir,
    [Parameter(Mandatory = $true)][string]$DestDir,
    [int]$DeleteWaitMs = 600,
    [int]$DeleteMaxWaitMs = 4000,
    [switch]$ForceResync
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Normalize-PathStr([string]$p) {
    $full = [System.IO.Path]::GetFullPath($p)
    if ($full.Length -gt 3) {
        $full = $full.TrimEnd('\', '/')
    }
    return $full
}

function Is-DriveRoot([string]$p) {
    return ($p -match '^[A-Za-z]:\\?$')
}

function Get-RelativePath([string]$root, [string]$fullPath) {
    $prefix = $root
    if (-not $prefix.EndsWith('\')) { $prefix += '\' }
    if ($fullPath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $fullPath.Substring($prefix.Length)
    }
    throw "Path '$fullPath' is outside root '$root'"
}

function Get-TreeSnapshot([string]$root, [bool]$skipReparse = $true) {
    $files = New-Object 'System.Collections.Generic.Dictionary[string, object]' ([System.StringComparer]::OrdinalIgnoreCase)
    $dirs  = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    if (-not [System.IO.Directory]::Exists($root)) {
        return @{ Files = $files; Dirs = $dirs }
    }

    $stack = New-Object 'System.Collections.Generic.Stack[string]'
    $stack.Push($root)

    while ($stack.Count -gt 0) {
        $cur = $stack.Pop()
        $di = New-Object System.IO.DirectoryInfo($cur)

        foreach ($sub in $di.GetDirectories()) {
            if ($skipReparse -and (($sub.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)) {
                Write-Host "  [SKIP-LINK] $($sub.FullName)" -ForegroundColor Yellow
                continue
            }
            $relDir = Get-RelativePath $root $sub.FullName
            [void]$dirs.Add($relDir)
            $stack.Push($sub.FullName)
        }

        foreach ($fi in $di.GetFiles()) {
            if ($skipReparse -and (($fi.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)) {
                Write-Host "  [SKIP-LINK] $($fi.FullName)" -ForegroundColor Yellow
                continue
            }
            $relFile = Get-RelativePath $root $fi.FullName
            if ($relFile -ieq '.git\index.lock') {
                Write-Host "  [SKIP-LOCK] $relFile" -ForegroundColor Yellow
                continue
            }
            $files[$relFile] = [PSCustomObject]@{
                FullPath = $fi.FullName
                Size     = [long]$fi.Length
                Ticks    = [long]$fi.LastWriteTimeUtc.Ticks
            }
        }
    }

    return @{ Files = $files; Dirs = $dirs }
}

function Clear-FileAttributesSafe([string]$path) {
    try {
        if ([System.IO.File]::Exists($path)) {
            [System.IO.File]::SetAttributes($path, [System.IO.FileAttributes]::Normal)
        }
    } catch {
        # Ignore attribute reset failure on virtual mounts and try delete anyway
    }
}

function Remove-FileAndWait([string]$path, [int]$waitMs, [int]$maxWaitMs) {
    if (-not [System.IO.File]::Exists($path)) {
        return $true
    }
    Clear-FileAttributesSafe $path
    [System.IO.File]::Delete($path)

    $elapsed = 0
    if ($waitMs -gt 0) {
        Start-Sleep -Milliseconds $waitMs
        $elapsed += $waitMs
    }
    while ([System.IO.File]::Exists($path) -and $elapsed -lt $maxWaitMs) {
        Start-Sleep -Milliseconds 300
        $elapsed += 300
    }
    return (-not [System.IO.File]::Exists($path))
}

function Get-FileSha256([string]$path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.File]::OpenRead($path)
    try {
        $bytes = $sha.ComputeHash($fs)
        return ([System.BitConverter]::ToString($bytes) -replace '-', '').ToLowerInvariant()
    } finally {
        $fs.Dispose()
        $sha.Dispose()
    }
}

function Get-SyncPriority([string]$relPath) {
    # Order:
    #   0: normal workspace files (images, docs, scripts)
    #   1: .git\objects\* (objects MUST exist before refs point to them)
    #   2: other .git\* metadata
    #   3: .git\index, .git\packed-refs, .git\refs\*, .git\HEAD (very last)
    if (-not ($relPath -like '.git\*' -or $relPath -eq '.git')) {
        return 0
    }
    if ($relPath -like '.git\objects\*') {
        return 1
    }
    if ($relPath -eq '.git\HEAD' -or $relPath -eq '.git\index' -or $relPath -eq '.git\packed-refs' -or $relPath -like '.git\refs\*') {
        return 3
    }
    return 2
}

function Is-GitMutableMeta([string]$relPath) {
    if (-not ($relPath -like '.git\*')) { return $false }
    if ($relPath -like '.git\objects\*') { return $false }
    return $true
}

function Get-ManifestPath([string]$src, [string]$dst) {
    $dir = Join-Path $env:LOCALAPPDATA 'GitBaiduMirror'
    if (-not [System.IO.Directory]::Exists($dir)) {
        [void][System.IO.Directory]::CreateDirectory($dir)
    }
    $key = ($src.ToLowerInvariant() + '|' + $dst.ToLowerInvariant())
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($key)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = ([System.BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').Substring(0, 16).ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
    return (Join-Path $dir ("manifest_" + $hash + ".json"))
}

function Load-Manifest([string]$path) {
    $map = New-Object 'System.Collections.Generic.Dictionary[string, object]' ([System.StringComparer]::OrdinalIgnoreCase)
    if (-not [System.IO.File]::Exists($path)) {
        return @{ Exists = $false; Data = $map }
    }
    try {
        $raw = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
        if ([string]::IsNullOrWhiteSpace($raw)) {
            return @{ Exists = $false; Data = $map }
        }
        $obj = $raw | ConvertFrom-Json
        if ($null -ne $obj) {
            foreach ($prop in $obj.PSObject.Properties) {
                $val = $prop.Value
                $map[$prop.Name] = [PSCustomObject]@{
                    Size   = [long]$val.s
                    Ticks  = [long]$val.t
                    Sha256 = [string]$val.h
                }
            }
        }
        return @{ Exists = $true; Data = $map }
    } catch {
        Write-Host "  [WARNING] Could not read local manifest; falling back to bootstrap scan: $($_.Exception.Message)" -ForegroundColor Yellow
        return @{ Exists = $false; Data = $map }
    }
}

function Save-Manifest([string]$path, $map) {
    $ordered = [ordered]@{}
    foreach ($k in ($map.Keys | Sort-Object)) {
        $v = $map[$k]
        $ordered[$k] = [ordered]@{
            s = [long]$v.Size
            t = [long]$v.Ticks
            h = [string]$v.Sha256
        }
    }
    $json = $ordered | ConvertTo-Json -Depth 4
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $json, $utf8NoBom)
}

function Get-ConflictBaseCandidate([string]$relPath) {
    $leaf = [System.IO.Path]::GetFileName($relPath)
    $parent = [System.IO.Path]::GetDirectoryName($relPath)
    if ($leaf -match '^(.+)_(\d{8}_\d{6})(\.[^.]+)?$') {
        $baseLeaf = $matches[1] + $matches[3]
        if ([string]::IsNullOrEmpty($parent)) {
            return $baseLeaf
        }
        return (Join-Path $parent $baseLeaf)
    }
    return $null
}

# --- Validate Paths ---
$src = Normalize-PathStr $SourceDir
$dst = Normalize-PathStr $DestDir

if (-not [System.IO.Directory]::Exists($src)) {
    throw "Source directory not found: $src"
}
if (-not [System.IO.Directory]::Exists((Join-Path $src '.git'))) {
    throw "Missing .git folder in source: $src"
}
if ((Is-DriveRoot $src) -or (Is-DriveRoot $dst)) {
    throw "Refusing to sync directly to/from a drive root."
}
if ($src.Equals($dst, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Source and destination cannot be identical: $dst"
}
$srcPrefix = $src + '\'
$dstPrefix = $dst + '\'
if ($dst.StartsWith($srcPrefix, [System.StringComparison]::OrdinalIgnoreCase) -or $src.StartsWith($dstPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Source and destination cannot be nested inside each other."
}

$dstDrive = [System.IO.Path]::GetPathRoot($dst)
if (-not [System.IO.Directory]::Exists($dstDrive)) {
    throw "Destination drive not accessible: $dstDrive"
}

if (-not [System.IO.Directory]::Exists($dst)) {
    [void][System.IO.Directory]::CreateDirectory($dst)
}

Write-Host "  Source : $src"
Write-Host "  Target : $dst"
Write-Host "  Mode   : Local-Manifest Diff + Delete-Before-Copy (avoids overwrite rename)"
Write-Host ""

$manifestPath = Get-ManifestPath $src $dst
$manifestLoad = Load-Manifest $manifestPath
$manifestExists = $manifestLoad.Exists -and (-not $ForceResync)
$manifest = $manifestLoad.Data

if ($manifestExists) {
    Write-Host "  [INFO] Using local sync manifest ($($manifest.Count) tracked files)."
} else {
    Write-Host "  [INFO] First-time manifest bootstrap (will skip unchanged matching-size files already on target)."
}

Write-Host "  [INFO] Scanning local and target trees (metadata only, no cloud file reads)..."
$srcSnap = Get-TreeSnapshot $src $true
$dstSnap = Get-TreeSnapshot $dst $false

if ($srcSnap.Files.Count -eq 0) {
    throw "Source directory contains 0 files. Aborting to prevent accidental target wipe."
}

# --- Warn about pre-existing timestamped conflict duplicates on target ---
$preConflicts = New-Object 'System.Collections.Generic.List[string]'
foreach ($rel in $dstSnap.Files.Keys) {
    $baseCand = Get-ConflictBaseCandidate $rel
    if ($null -ne $baseCand -and ($srcSnap.Files.ContainsKey($baseCand) -or $dstSnap.Files.ContainsKey($baseCand))) {
        $preConflicts.Add($rel)
    }
}
if ($preConflicts.Count -gt 0) {
    Write-Host "  [INFO] Found $($preConflicts.Count) conflict-named extra file(s) on target (will clean up):" -ForegroundColor Yellow
    foreach ($c in ($preConflicts | Sort-Object | Select-Object -First 20)) {
        Write-Host "         - $c" -ForegroundColor Yellow
    }
    if ($preConflicts.Count -gt 20) {
        Write-Host "         ... and $($preConflicts.Count - 20) more" -ForegroundColor Yellow
    }
}

# --- Sync Missing Directories ---
$createdDirs = 0
foreach ($relDir in ($srcSnap.Dirs | Sort-Object { $_.Length })) {
    if (-not $dstSnap.Dirs.Contains($relDir)) {
        $dstDirFull = Join-Path $dst $relDir
        if (-not [System.IO.Directory]::Exists($dstDirFull)) {
            [void][System.IO.Directory]::CreateDirectory($dstDirFull)
            $createdDirs++
        }
    }
}

# --- Decide Copy / Replace / Skip List ---
$toCopy = New-Object 'System.Collections.Generic.List[object]'
$skippedCount = 0
$newManifest = New-Object 'System.Collections.Generic.Dictionary[string, object]' ([System.StringComparer]::OrdinalIgnoreCase)

foreach ($rel in $srcSnap.Files.Keys) {
    $sInfo = $srcSnap.Files[$rel]
    $existsOnDst = $dstSnap.Files.ContainsKey($rel)
    $dInfo = $null
    if ($existsOnDst) { $dInfo = $dstSnap.Files[$rel] }

    $action = 'SKIP'
    $reason = ''
    $shaVal = ''

    if (-not $existsOnDst) {
        $action = 'COPY'
        $reason = 'New'
    } elseif ($manifestExists -and $manifest.ContainsKey($rel)) {
        $mInfo = $manifest[$rel]
        $shaVal = $mInfo.Sha256
        if ($sInfo.Size -ne $mInfo.Size) {
            $action = 'REPLACE'
            $reason = 'Size changed'
            $shaVal = ''
        } elseif ($sInfo.Ticks -ne $mInfo.Ticks) {
            # Compute local SHA256 only when size matches and timestamp changed (never reads D:)
            if ($sInfo.Size -le 52428800) {
                $curSha = Get-FileSha256 $sInfo.FullPath
                if (-not [string]::IsNullOrEmpty($mInfo.Sha256) -and $curSha -eq $mInfo.Sha256) {
                    $action = 'SKIP'
                    $shaVal = $curSha
                } else {
                    $action = 'REPLACE'
                    $reason = 'Timestamp/content changed'
                    $shaVal = $curSha
                }
            } else {
                $action = 'REPLACE'
                $reason = 'Timestamp changed (>50MB)'
                $shaVal = ''
            }
        }
    } elseif ($manifestExists -and (-not $manifest.ContainsKey($rel))) {
        # Exists on D: but was never recorded in local manifest
        if ($sInfo.Size -ne $dInfo.Size -or (Is-GitMutableMeta $rel)) {
            $action = 'REPLACE'
            $reason = 'Untracked/meta sync'
        } else {
            $action = 'SKIP'
        }
    } else {
        # Bootstrap pass (no manifest yet)
        if ($ForceResync) {
            $action = 'REPLACE'
            $reason = 'ForceResync'
        } elseif ($sInfo.Size -ne $dInfo.Size) {
            $action = 'REPLACE'
            $reason = 'Bootstrap size mismatch'
        } elseif (Is-GitMutableMeta $rel) {
            # Ensure .git metadata (HEAD, index, refs, etc.) matches local C: on first run
            $action = 'REPLACE'
            $reason = 'Bootstrap .git meta'
        } elseif ($sInfo.Ticks -gt ($dInfo.Ticks + 20000000)) {
            # Local file is strictly newer than target by >2 seconds
            $action = 'REPLACE'
            $reason = 'Bootstrap newer'
        } else {
            # Same size and target timestamp is newer/equal (likely drifted upload time on D:)
            $action = 'SKIP'
        }
    }

    if ($action -eq 'SKIP') {
        $skippedCount++
        $newManifest[$rel] = [PSCustomObject]@{
            Size   = $sInfo.Size
            Ticks  = $sInfo.Ticks
            Sha256 = $shaVal
        }
    } else {
        $toCopy.Add([PSCustomObject]@{
            Rel      = $rel
            Action   = $action
            Reason   = $reason
            SrcInfo  = $sInfo
            Sha256   = $shaVal
            Priority = (Get-SyncPriority $rel)
        })
    }
}

# --- Execute Copies & Delete-Before-Copy Replacements ---
$copiedNew = 0
$replaced = 0
$deletedExtras = 0
$failed = New-Object 'System.Collections.Generic.List[string]'

$sortedCopy = $toCopy | Sort-Object @{ Expression = { $_.Priority } }, @{ Expression = { $_.Rel } }
$totalWork = $toCopy.Count
$idx = 0

try {
    foreach ($item in $sortedCopy) {
        $idx++
        $rel = $item.Rel
        $srcFull = $item.SrcInfo.FullPath
        $dstFull = Join-Path $dst $rel
        $dstParent = [System.IO.Path]::GetDirectoryName($dstFull)

        try {
            if (-not [System.IO.Directory]::Exists($dstParent)) {
                [void][System.IO.Directory]::CreateDirectory($dstParent)
            }

            if ($item.Action -eq 'REPLACE') {
                Write-Host ("  [{0}/{1}] [REPLACE] {2} ({3})" -f $idx, $totalWork, $rel, $item.Reason)
                $removed = Remove-FileAndWait $dstFull $DeleteWaitMs $DeleteMaxWaitMs
                if (-not $removed) {
                    throw "Existing target file did not disappear after delete (CloudDrive2 may still be busy)."
                }
            } else {
                Write-Host ("  [{0}/{1}] [NEW]     {2}" -f $idx, $totalWork, $rel)
            }

            [System.IO.File]::Copy($srcFull, $dstFull, $false)

            $hashToStore = $item.Sha256
            if ([string]::IsNullOrEmpty($hashToStore) -and $item.SrcInfo.Size -le 52428800) {
                $hashToStore = Get-FileSha256 $srcFull
            }

            $newManifest[$rel] = [PSCustomObject]@{
                Size   = $item.SrcInfo.Size
                Ticks  = $item.SrcInfo.Ticks
                Sha256 = $hashToStore
            }

            if ($item.Action -eq 'REPLACE') { $replaced++ } else { $copiedNew++ }
        } catch {
            Write-Host "  [FAILED]  $rel -> $($_.Exception.Message)" -ForegroundColor Red
            $failed.Add("$rel : $($_.Exception.Message)")
            if ($manifestExists -and $manifest.ContainsKey($rel)) {
                $newManifest[$rel] = $manifest[$rel]
            }
        }
    }

    # --- Remove Extra Files on Target (Mirror Cleanup) ---
    foreach ($rel in ($dstSnap.Files.Keys | Sort-Object)) {
        if (-not $srcSnap.Files.ContainsKey($rel)) {
            $dstFull = $dstSnap.Files[$rel].FullPath
            try {
                Write-Host "  [CLEAN]   $rel" -ForegroundColor DarkYellow
                $removed = Remove-FileAndWait $dstFull 150 2000
                if (-not $removed) {
                    throw "Target extra file still exists after delete."
                }
                $deletedExtras++
            } catch {
                Write-Host "  [FAILED-CLEAN] $rel -> $($_.Exception.Message)" -ForegroundColor Red
                $failed.Add("CLEAN $rel : $($_.Exception.Message)")
            }
        }
    }

    # --- Remove Extra Empty Directories Bottom-Up ---
    foreach ($relDir in ($dstSnap.Dirs | Sort-Object { $_.Length } -Descending)) {
        if (-not $srcSnap.Dirs.Contains($relDir)) {
            $dstDirFull = Join-Path $dst $relDir
            try {
                if ([System.IO.Directory]::Exists($dstDirFull)) {
                    [System.IO.Directory]::Delete($dstDirFull, $true)
                }
            } catch {
                Write-Host "  [WARNING] Could not remove extra dir '$relDir': $($_.Exception.Message)" -ForegroundColor Yellow
            }
        }
    }
} finally {
    Save-Manifest $manifestPath $newManifest
}

# --- Final Quick Summary ---
Write-Host ""
Write-Host "------------------ SYNC SUMMARY ------------------"
Write-Host "  Directories Created : $createdDirs"
Write-Host "  New Files Copied    : $copiedNew"
Write-Host "  Files Replaced      : $replaced (delete-before-copy)"
Write-Host "  Unchanged Skipped   : $skippedCount"
Write-Host "  Extras Cleaned      : $deletedExtras"
Write-Host "  Failed              : $($failed.Count)"
Write-Host "  Manifest File       : $manifestPath"
Write-Host "--------------------------------------------------"

if ($failed.Count -gt 0) {
    throw "$($failed.Count) file(s) failed to sync."
}