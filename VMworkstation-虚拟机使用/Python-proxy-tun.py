#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
VMware Workstation 宿主机 / 子机 代理一键配置与还原工具（仅使用 Python 标准库）

功能覆盖：
1. 宿主机（host）：
   - 设置用户级环境变量：HTTP_PROXY / HTTPS_PROXY / NO_PROXY（CMD、PowerShell、VS Code 终端）
   - 设置 Git 全局代理：http.proxy / https.proxy
   - 写入 Git Bash ~/.bashrc（含小写 http_proxy）并确保 ~/.bash_profile 加载它
   - 自动检测 VMnet8 IPv4 与网段，创建/更新 Windows 防火墙入站规则
   - 不改动宿主机 Windows 系统代理（仍由 Clash Party 管理）
2. 子机（guest）：
   - 设置 Windows 系统代理（ProxyEnable / ProxyServer）并刷新 WinINet
   - 设置用户级环境变量、Git 全局代理、Git Bash ~/.bashrc
   - 自动根据子机网段推断宿主机 VMnet8 IP 作为默认值（IP 变更后直接回车或重填即可）
3. 备份与还原：
   - 首次启用时自动保存原始状态到 %USERPROFILE%\\.proxy_manager\\backup_<role>.json
   - IP 变更后再次执行“启用/更新”不会覆盖原始备份
   - 支持一键恢复原始配置
"""

import argparse
import base64
import ctypes
import ipaddress
import json
import os
import re
import shutil
import socket
import subprocess
import sys
from ctypes import wintypes
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

if os.name != "nt":
    print("此脚本仅支持 Windows 系统。", file=sys.stderr)
    sys.exit(1)

import winreg

# ======================== 默认参数 ========================

DEFAULT_PORT = 7890
DEFAULT_RULE_NAME = "Clash Party Proxy 7890"
DEFAULT_PROXY_OVERRIDE = (
    "localhost;127.*;192.168.*;10.*;"
    "172.16.*;172.17.*;172.18.*;172.19.*;172.20.*;172.21.*;172.22.*;172.23.*;"
    "172.24.*;172.25.*;172.26.*;172.27.*;172.28.*;172.29.*;172.30.*;172.31.*;"
    "<local>"
)

ENV_REG_PATH = r"Environment"
INET_REG_PATH = r"Software\Microsoft\Windows\CurrentVersion\Internet Settings"

ENV_KEYS = ["HTTP_PROXY", "HTTPS_PROXY", "NO_PROXY"]
SYS_PROXY_KEYS = ["ProxyEnable", "ProxyServer", "ProxyOverride", "AutoConfigURL"]
GIT_KEYS = ["http.proxy", "https.proxy"]

BASHRC_START = "# >>> proxy_manager >>>"
BASHRC_END = "# <<< proxy_manager <<<"
PROFILE_START = "# >>> proxy_manager_source >>>"
PROFILE_END = "# <<< proxy_manager_source <<<"

BACKUP_DIR = Path.home() / ".proxy_manager"

# ======================== 基础工具 ========================


def info(msg: str) -> None:
    print(f"[INFO] {msg}")


def ok(msg: str) -> None:
    print(f"[ OK ] {msg}")


def warn(msg: str) -> None:
    print(f"[WARN] {msg}")


def err(msg: str) -> None:
    print(f"[ERR ] {msg}", file=sys.stderr)


def backup_path(role: str) -> Path:
    return BACKUP_DIR / f"backup_{role}.json"


def load_backup(role: str, custom_path: Optional[Path] = None) -> Dict[str, Any]:
    path = custom_path or backup_path(role)
    if not path.exists():
        return {}
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        warn(f"读取备份文件失败 ({path}): {e}")
        return {}


def save_backup(role: str, data: Dict[str, Any], custom_path: Optional[Path] = None) -> Path:
    path = custom_path or backup_path(role)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return path


def delete_backup(role: str, custom_path: Optional[Path] = None) -> None:
    path = custom_path or backup_path(role)
    if path.exists():
        path.unlink()


def is_admin() -> bool:
    try:
        return bool(ctypes.windll.shell32.IsUserAnAdmin())
    except Exception:
        return False


def relaunch_as_admin(args: List[str]) -> bool:
    script = str(Path(__file__).resolve())
    cmdline = subprocess.list2cmdline([script] + args)
    try:
        ret = ctypes.windll.shell32.ShellExecuteW(
            None, "runas", sys.executable, cmdline, str(Path.cwd()), 1
        )
        return ret > 32
    except Exception as e:
        err(f"提权启动失败: {e}")
        return False


def ps_quote(value: str) -> str:
    return "'" + str(value).replace("'", "''") + "'"


def ps_str_array(values: List[str]) -> str:
    return "@(" + ", ".join(ps_quote(v) for v in values) + ")"


def run_ps(script: str) -> subprocess.CompletedProcess:
    if not shutil.which("powershell"):
        raise RuntimeError("未找到 powershell 命令。")
    full_script = (
        "$ProgressPreference = 'SilentlyContinue'\n"
        "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8\n"
        + script
    )
    encoded = base64.b64encode(full_script.encode("utf-16le")).decode("ascii")
    return subprocess.run(
        ["powershell", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def prompt_str(label: str, default: str = "") -> str:
    suffix = f" [{default}]" if default else ""
    val = input(f"{label}{suffix}: ").strip()
    return val if val else default


def prompt_yes_no(label: str, default_yes: bool = True) -> bool:
    hint = "[Y/n]" if default_yes else "[y/N]"
    val = input(f"{label} {hint}: ").strip().lower()
    if not val:
        return default_yes
    return val in ("y", "yes", "是")


def validate_ipv4(ip_str: str) -> str:
    return str(ipaddress.IPv4Address(ip_str.strip()))


def validate_port(port_str: str) -> int:
    port = int(port_str.strip())
    if not (1 <= port <= 65535):
        raise ValueError("端口必须在 1～65535 之间。")
    return port


def validate_subnet(subnet_str: str) -> str:
    return str(ipaddress.IPv4Network(subnet_str.strip(), strict=False))


# ======================== 网络自动检测 ========================


def detect_vmnet8_interfaces() -> List[Dict[str, Any]]:
    script = r"""
$items = @(
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.InterfaceAlias -like '*VMnet8*' -and $_.IPAddress -notlike '169.254.*' } |
    Select-Object InterfaceAlias, IPAddress, PrefixLength
)
if ($items.Count -gt 0) {
    $items | ConvertTo-Json -Compress
}
"""
    try:
        res = run_ps(script)
        raw = res.stdout.strip()
        if not raw:
            return []
        data = json.loads(raw)
        if isinstance(data, dict):
            data = [data]
        result = []
        for item in data:
            ip = item["IPAddress"]
            prefix = int(item["PrefixLength"])
            subnet = str(ipaddress.IPv4Interface(f"{ip}/{prefix}").network)
            result.append(
                {
                    "alias": item.get("InterfaceAlias", "VMnet8"),
                    "ip": ip,
                    "prefix": prefix,
                    "subnet": subnet,
                }
            )
        return result
    except Exception:
        return []


def detect_guest_network_guess() -> Tuple[Optional[str], Optional[str], Optional[str]]:
    """返回 (guest_ip, guessed_host_ip, subnet)"""
    script = r"""
$cfg = @(
    Get-NetIPConfiguration -ErrorAction SilentlyContinue |
    Where-Object { $_.IPv4DefaultGateway -ne $null -and $_.IPv4Address -ne $null }
)
if ($cfg.Count -gt 0) {
    $c = $cfg[0]
    [PSCustomObject]@{
        IPAddress    = $c.IPv4Address[0].IPAddress
        PrefixLength = $c.IPv4Address[0].PrefixLength
        Gateway      = $c.IPv4DefaultGateway[0].NextHop
    } | ConvertTo-Json -Compress
}
"""
    try:
        res = run_ps(script)
        raw = res.stdout.strip()
        if not raw:
            return None, None, None
        data = json.loads(raw)
        guest_ip = data["IPAddress"]
        prefix = int(data["PrefixLength"])
        net = ipaddress.IPv4Interface(f"{guest_ip}/{prefix}").network
        guessed_host = None
        if net.prefixlen <= 30:
            guessed_host = str(net.network_address + 1)
        return guest_ip, guessed_host, str(net)
    except Exception:
        return None, None, None


# ======================== 环境变量（HKCU\Environment） ========================


def broadcast_env_change() -> None:
    try:
        user32 = ctypes.windll.user32
        send = user32.SendMessageTimeoutW
        send.argtypes = [
            wintypes.HWND,
            wintypes.UINT,
            wintypes.WPARAM,
            wintypes.LPCWSTR,
            wintypes.UINT,
            wintypes.UINT,
            ctypes.POINTER(ctypes.c_size_t),
        ]
        send.restype = ctypes.c_ssize_t
        res = ctypes.c_size_t(0)
        send(0xFFFF, 0x001A, 0, "Environment", 0x0002, 5000, ctypes.byref(res))
    except Exception as e:
        warn(f"广播环境变量变更失败（重开终端仍会生效）: {e}")


def read_user_env_map() -> Dict[str, Dict[str, Any]]:
    """返回 {大写变量名: {'name': 原始大小写名称, 'value': 值, 'type': 注册表类型}}"""
    found: Dict[str, Dict[str, Any]] = {}
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, ENV_REG_PATH, 0, winreg.KEY_READ) as key:
            idx = 0
            while True:
                try:
                    name, val, reg_type = winreg.EnumValue(key, idx)
                    found[name.upper()] = {"name": name, "value": val, "type": reg_type}
                    idx += 1
                except OSError:
                    break
    except FileNotFoundError:
        pass
    return found


def backup_user_env(backup: Dict[str, Any]) -> None:
    if "env" in backup:
        return
    current = read_user_env_map()
    snap: Dict[str, Any] = {}
    for k in ENV_KEYS:
        if k in current:
            snap[k] = {"exists": True, **current[k]}
        else:
            snap[k] = {"exists": False}
    backup["env"] = snap


def apply_user_env(proxy_url: str, no_proxy: str) -> None:
    current = read_user_env_map()
    desired = {
        "HTTP_PROXY": proxy_url,
        "HTTPS_PROXY": proxy_url,
        "NO_PROXY": no_proxy,
    }
    with winreg.CreateKeyEx(
        winreg.HKEY_CURRENT_USER, ENV_REG_PATH, 0, winreg.KEY_SET_VALUE
    ) as key:
        for k, val in desired.items():
            # 若原键名大小写不同，先删除旧键名避免大小写混乱
            if k in current and current[k]["name"] != k:
                try:
                    winreg.DeleteValue(key, current[k]["name"])
                except FileNotFoundError:
                    pass
            winreg.SetValueEx(key, k, 0, winreg.REG_SZ, val)
    broadcast_env_change()
    ok(f"用户级环境变量已设置: HTTP_PROXY / HTTPS_PROXY = {proxy_url}，NO_PROXY = {no_proxy}")


def restore_user_env(backup: Dict[str, Any]) -> None:
    snap = backup.get("env")
    current = read_user_env_map()
    with winreg.CreateKeyEx(
        winreg.HKEY_CURRENT_USER, ENV_REG_PATH, 0, winreg.KEY_SET_VALUE
    ) as key:
        for k in ENV_KEYS:
            # 清理当前任意大小写的同名项
            if k in current:
                try:
                    winreg.DeleteValue(key, current[k]["name"])
                except FileNotFoundError:
                    pass
            if snap and snap.get(k, {}).get("exists"):
                item = snap[k]
                winreg.SetValueEx(key, item["name"], 0, int(item["type"]), item["value"])
    broadcast_env_change()
    ok("用户级环境变量已还原（新开 CMD / PowerShell / VS Code 后生效）。")


# ======================== Windows 系统代理（仅子机使用） ========================


def refresh_wininet() -> None:
    try:
        wininet = ctypes.windll.wininet
        wininet.InternetSetOptionW.argtypes = [
            wintypes.LPVOID,
            wintypes.DWORD,
            wintypes.LPVOID,
            wintypes.DWORD,
        ]
        wininet.InternetSetOptionW.restype = wintypes.BOOL
        wininet.InternetSetOptionW(None, 39, None, 0)  # INTERNET_OPTION_SETTINGS_CHANGED
        wininet.InternetSetOptionW(None, 37, None, 0)  # INTERNET_OPTION_REFRESH
    except Exception as e:
        warn(f"刷新 WinINet 代理缓存失败（请手动重启浏览器或在设置页点保存）: {e}")


def read_sys_proxy() -> Dict[str, Any]:
    snap: Dict[str, Any] = {}
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, INET_REG_PATH, 0, winreg.KEY_READ) as key:
            for k in SYS_PROXY_KEYS:
                try:
                    val, reg_type = winreg.QueryValueEx(key, k)
                    snap[k] = {"exists": True, "value": val, "type": reg_type}
                except FileNotFoundError:
                    snap[k] = {"exists": False}
    except FileNotFoundError:
        for k in SYS_PROXY_KEYS:
            snap[k] = {"exists": False}
    return snap


def backup_sys_proxy(backup: Dict[str, Any]) -> None:
    if "sys_proxy" in backup:
        return
    backup["sys_proxy"] = read_sys_proxy()


def apply_sys_proxy(host_ip: str, port: int) -> None:
    current = read_sys_proxy()
    proxy_server = f"{host_ip}:{port}"
    with winreg.CreateKeyEx(
        winreg.HKEY_CURRENT_USER, INET_REG_PATH, 0, winreg.KEY_SET_VALUE
    ) as key:
        winreg.SetValueEx(key, "ProxyEnable", 0, winreg.REG_DWORD, 1)
        winreg.SetValueEx(key, "ProxyServer", 0, winreg.REG_SZ, proxy_server)
        if not current.get("ProxyOverride", {}).get("exists") or not str(
            current["ProxyOverride"].get("value", "")
        ).strip():
            winreg.SetValueEx(key, "ProxyOverride", 0, winreg.REG_SZ, DEFAULT_PROXY_OVERRIDE)
        if current.get("AutoConfigURL", {}).get("exists"):
            try:
                winreg.DeleteValue(key, "AutoConfigURL")
            except FileNotFoundError:
                pass
    refresh_wininet()
    ok(f"子机 Windows 系统代理已启用: {proxy_server}")


def restore_sys_proxy(backup: Dict[str, Any]) -> None:
    snap = backup.get("sys_proxy")
    with winreg.CreateKeyEx(
        winreg.HKEY_CURRENT_USER, INET_REG_PATH, 0, winreg.KEY_SET_VALUE
    ) as key:
        if snap:
            for k in SYS_PROXY_KEYS:
                item = snap.get(k, {"exists": False})
                if item.get("exists"):
                    winreg.SetValueEx(key, k, 0, int(item["type"]), item["value"])
                else:
                    try:
                        winreg.DeleteValue(key, k)
                    except FileNotFoundError:
                        pass
        else:
            winreg.SetValueEx(key, "ProxyEnable", 0, winreg.REG_DWORD, 0)
    refresh_wininet()
    ok("子机 Windows 系统代理已还原。")


# ======================== Git 全局代理 ========================


def has_git() -> bool:
    return shutil.which("git") is not None


def git_get_global(key: str) -> Optional[str]:
    res = subprocess.run(
        ["git", "config", "--global", "--get", key],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if res.returncode == 0:
        return res.stdout.strip()
    return None


def backup_git(backup: Dict[str, Any]) -> None:
    if "git" in backup or not has_git():
        return
    snap: Dict[str, Any] = {}
    for k in GIT_KEYS:
        val = git_get_global(k)
        snap[k] = {"exists": val is not None, "value": val or ""}
    backup["git"] = snap


def apply_git(proxy_url: str) -> None:
    if not has_git():
        info("未检测到 git 命令，跳过 Git 全局代理配置。")
        return
    for k in GIT_KEYS:
        res = subprocess.run(
            ["git", "config", "--global", k, proxy_url],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        if res.returncode != 0:
            warn(f"设置 git {k} 失败: {res.stderr.strip()}")
            return
    ok(f"Git 全局代理已设置: http.proxy / https.proxy = {proxy_url}")


def restore_git(backup: Dict[str, Any]) -> None:
    if not has_git():
        info("未检测到 git 命令，跳过 Git 全局代理还原。")
        return
    snap = backup.get("git")
    for k in GIT_KEYS:
        if snap and snap.get(k, {}).get("exists"):
            subprocess.run(
                ["git", "config", "--global", k, snap[k]["value"]],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
            )
        else:
            subprocess.run(
                ["git", "config", "--global", "--unset", k],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
            )
    ok("Git 全局代理已还原。")


# ======================== Git Bash (~/.bashrc & ~/.bash_profile) ========================


def remove_managed_block(text: str, start: str, end: str) -> str:
    pattern = re.compile(rf"\n?{re.escape(start)}[\s\S]*?{re.escape(end)}\n?")
    cleaned = pattern.sub("\n", text)
    cleaned = re.sub(r"\n{3,}", "\n\n", cleaned)
    return cleaned


def backup_bash(backup: Dict[str, Any]) -> None:
    if "bash" in backup:
        return
    bashrc = Path.home() / ".bashrc"
    profile = Path.home() / ".bash_profile"
    backup["bash"] = {
        "bashrc_existed": bashrc.exists(),
        "profile_existed": profile.exists(),
        "profile_modified": False,
    }


def apply_bash(proxy_url: str, no_proxy: str, backup: Dict[str, Any]) -> None:
    bashrc = Path.home() / ".bashrc"
    profile = Path.home() / ".bash_profile"

    block = "\n".join(
        [
            BASHRC_START,
            f'export http_proxy="{proxy_url}"',
            f'export https_proxy="{proxy_url}"',
            f'export HTTP_PROXY="{proxy_url}"',
            f'export HTTPS_PROXY="{proxy_url}"',
            f'export no_proxy="{no_proxy}"',
            f'export NO_PROXY="{no_proxy}"',
            BASHRC_END,
        ]
    )

    old_bashrc = (
        bashrc.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
        if bashrc.exists()
        else ""
    )
    cleaned_bashrc = remove_managed_block(old_bashrc, BASHRC_START, BASHRC_END).rstrip()
    new_bashrc = (cleaned_bashrc + "\n\n" + block + "\n") if cleaned_bashrc else (block + "\n")
    with bashrc.open("w", encoding="utf-8", newline="\n") as f:
        f.write(new_bashrc)

    # Git Bash 登录 shell 默认读取 ~/.bash_profile；若未加载 ~/.bashrc，则补充引用块
    old_profile = (
        profile.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
        if profile.exists()
        else ""
    )
    stripped_profile = remove_managed_block(old_profile, PROFILE_START, PROFILE_END)
    if ".bashrc" not in stripped_profile:
        src_block = "\n".join(
            [
                PROFILE_START,
                '[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"',
                PROFILE_END,
            ]
        )
        base = stripped_profile.rstrip()
        new_profile = (base + "\n\n" + src_block + "\n") if base else (src_block + "\n")
        with profile.open("w", encoding="utf-8", newline="\n") as f:
            f.write(new_profile)
        backup.setdefault("bash", {})["profile_modified"] = True

    ok("Git Bash 配置已更新（~/.bashrc，含大小写 proxy 变量）。")


def restore_bash(backup: Dict[str, Any]) -> None:
    bashrc = Path.home() / ".bashrc"
    profile = Path.home() / ".bash_profile"
    snap = backup.get("bash", {})

    if bashrc.exists():
        old_text = bashrc.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
        cleaned = remove_managed_block(old_text, BASHRC_START, BASHRC_END)
        if not cleaned.strip() and not snap.get("bashrc_existed", True):
            bashrc.unlink()
        else:
            with bashrc.open("w", encoding="utf-8", newline="\n") as f:
                f.write(cleaned.lstrip("\n"))

    if profile.exists() and (
        snap.get("profile_modified")
        or PROFILE_START in profile.read_text(encoding="utf-8", errors="replace")
    ):
        old_text = profile.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
        cleaned = remove_managed_block(old_text, PROFILE_START, PROFILE_END)
        if not cleaned.strip() and not snap.get("profile_existed", True):
            profile.unlink()
        else:
            with profile.open("w", encoding="utf-8", newline="\n") as f:
                f.write(cleaned.lstrip("\n"))

    ok("Git Bash 配置（~/.bashrc / ~/.bash_profile 中的托管块）已还原。")


# ======================== Windows 防火墙（仅宿主机使用） ========================


def query_firewall_rules(rule_name: str) -> Optional[List[Dict[str, Any]]]:
    """成功返回列表（无规则时为 []），无权限/失败返回 None"""
    script = f"""
$ErrorActionPreference = 'Stop'
$rules = @(Get-NetFirewallRule -DisplayName {ps_quote(rule_name)} -ErrorAction SilentlyContinue)
if ($rules.Count -eq 0) {{
    exit 0
}}
$out = foreach ($r in $rules) {{
    $addr = $r | Get-NetFirewallAddressFilter
    $port = $r | Get-NetFirewallPortFilter
    [PSCustomObject]@{{
        Name          = $r.Name
        DisplayName   = $r.DisplayName
        Enabled       = $r.Enabled.ToString()
        Action        = $r.Action.ToString()
        Profile       = $r.Profile.ToString()
        Direction     = $r.Direction.ToString()
        Protocol      = $port.Protocol.ToString()
        LocalPort     = @($port.LocalPort)
        RemoteAddress = @($addr.RemoteAddress)
    }}
}}
$out | ConvertTo-Json -Depth 4 -Compress
"""
    res = run_ps(script)
    if res.returncode != 0:
        return None
    raw = res.stdout.strip()
    if not raw:
        return []
    data = json.loads(raw)
    if isinstance(data, dict):
        return [data]
    return data


def apply_firewall_rule(
    rule_name: str,
    subnet: str,
    port: int,
    backup: Dict[str, Any],
    bkp_file: Path,
) -> bool:
    if not is_admin():
        err("修改 Windows 防火墙入站规则需要管理员权限。")
        return False

    existing = query_firewall_rules(rule_name)
    if existing is None:
        err("查询防火墙规则失败。")
        return False

    if not backup.get("firewall", {}).get("touched"):
        backup["firewall"] = {
            "touched": True,
            "rule_name": rule_name,
            "rules": existing,
        }
        save_backup("host", backup, custom_path=bkp_file)

    script = f"""
$ErrorActionPreference = 'Stop'
$rules = @(Get-NetFirewallRule -DisplayName {ps_quote(rule_name)} -ErrorAction SilentlyContinue)
if ($rules.Count -gt 0) {{
    $target = $rules[0]
    $curProf = $target.Profile.ToString()
    if ($curProf -ne 'Any' -and -not ($curProf -match 'Private' -and $curProf -match 'Public')) {{
        Set-NetFirewallRule -Name $target.Name -Profile Private,Public
    }}
    Set-NetFirewallRule -Name $target.Name -Enabled True -Action Allow -Direction Inbound
    $target | Get-NetFirewallPortFilter | Set-NetFirewallPortFilter -Protocol TCP -LocalPort {ps_quote(str(port))}
    $target | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress {ps_quote(subnet)}
    Write-Output "UPDATED"
}} else {{
    New-NetFirewallRule -DisplayName {ps_quote(rule_name)} -Direction Inbound -Action Allow -Enabled True -Protocol TCP -LocalPort {ps_quote(str(port))} -Profile Private,Public -RemoteAddress {ps_quote(subnet)} | Out-Null
    Write-Output "CREATED"
}}
"""
    res = run_ps(script)
    if res.returncode != 0:
        err(f"更新防火墙规则失败: {res.stderr.strip()}")
        return False
    mode_text = "更新" if "UPDATED" in res.stdout else "创建"
    ok(f"防火墙入站规则已{mode_text}: {rule_name} (TCP {port}, Remote={subnet})")
    return True


def restore_firewall_rule(backup: Dict[str, Any]) -> bool:
    fw = backup.get("firewall", {})
    if not fw.get("touched"):
        return True
    if not is_admin():
        err("还原 Windows 防火墙入站规则需要管理员权限。")
        return False

    rule_name = fw["rule_name"]
    orig_rules: List[Dict[str, Any]] = fw.get("rules", [])

    if not orig_rules:
        script = f"""
$ErrorActionPreference = 'Stop'
$rules = @(Get-NetFirewallRule -DisplayName {ps_quote(rule_name)} -ErrorAction SilentlyContinue)
if ($rules.Count -gt 0) {{
    $rules | Remove-NetFirewallRule
}}
"""
        res = run_ps(script)
        if res.returncode != 0:
            err(f"移除新建防火墙规则失败: {res.stderr.strip()}")
            return False
        ok(f"已移除脚本新建的防火墙规则: {rule_name}")
        return True

    lines = ["$ErrorActionPreference = 'Stop'"]
    for r in orig_rules:
        name_q = ps_quote(r["Name"])
        prof_items = [p.strip() for p in r.get("Profile", "Any").split(",") if p.strip()]
        prof_expr = ps_quote(prof_items[0]) if len(prof_items) == 1 else ps_str_array(prof_items)
        enabled_val = "True" if r.get("Enabled", "True").lower() == "true" else "False"
        action_val = r.get("Action", "Allow")
        direction_val = r.get("Direction", "Inbound")
        proto_val = r.get("Protocol", "TCP")
        remote_list = r.get("RemoteAddress") or ["Any"]
        remote_expr = ps_quote(remote_list[0]) if len(remote_list) == 1 else ps_str_array(remote_list)

        lines.append(
            f"$r = Get-NetFirewallRule -Name {name_q} -ErrorAction SilentlyContinue"
        )
        lines.append("if ($r) {")
        lines.append(
            f"  Set-NetFirewallRule -Name {name_q} -Enabled {enabled_val} -Action {action_val} -Direction {direction_val} -Profile {prof_expr}"
        )
        if proto_val.upper() in ("TCP", "UDP"):
            ports = [str(p) for p in (r.get("LocalPort") or ["Any"])]
            port_expr = ps_quote(ports[0]) if len(ports) == 1 else ps_str_array(ports)
            lines.append(
                f"  $r | Get-NetFirewallPortFilter | Set-NetFirewallPortFilter -Protocol {ps_quote(proto_val)} -LocalPort {port_expr}"
            )
        else:
            lines.append(
                f"  $r | Get-NetFirewallPortFilter | Set-NetFirewallPortFilter -Protocol {ps_quote(proto_val)}"
            )
        lines.append(
            f"  $r | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress {remote_expr}"
        )
        lines.append("}")

    res = run_ps("\n".join(lines))
    if res.returncode != 0:
        err(f"还原防火墙规则失败: {res.stderr.strip()}")
        return False
    ok(f"防火墙入站规则已还原至原始状态: {rule_name}")
    return True


# ======================== 连通性测试与状态查看 ========================


def test_connectivity(target_ip: str, port: int, label: str = "") -> None:
    prefix = f"[{label}] " if label else ""
    try:
        with socket.create_connection((target_ip, port), timeout=3):
            ok(f"{prefix}TCP 端口可达: {target_ip}:{port}")
    except Exception as e:
        err(f"{prefix}TCP 端口不可达 ({target_ip}:{port}): {e}")
        return

    curl_exe = shutil.which("curl.exe")
    if not curl_exe:
        info(f"{prefix}未找到 curl.exe，跳过 HTTPS 状态码测试。")
        return

    res = subprocess.run(
        [
            curl_exe,
            "-x",
            f"http://{target_ip}:{port}",
            "-I",
            "--max-time",
            "8",
            "https://www.google.com",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    status_lines = [line.strip() for line in res.stdout.splitlines() if line.startswith("HTTP/")]
    if res.returncode == 0 and status_lines:
        ok(f"{prefix}通过代理访问 Google 成功: {' -> '.join(status_lines)}")
    else:
        detail = res.stderr.strip().splitlines()[-1] if res.stderr.strip() else "未知错误"
        warn(f"{prefix}通过代理访问 Google 失败（请确认 Clash Party 已开启且节点可用）: {detail}")


def show_status() -> None:
    print("\n================ 当前代理与网络状态 ================")
    env_map = read_user_env_map()
    print("\n[用户级环境变量 HKCU\\Environment]")
    for k in ENV_KEYS:
        item = env_map.get(k)
        val = f"{item['name']} = {item['value']}" if item else f"{k} = (未设置)"
        print(f"  {val}")

    sys_proxy = read_sys_proxy()
    print("\n[Windows 系统代理]")
    en = sys_proxy.get("ProxyEnable", {})
    srv = sys_proxy.get("ProxyServer", {})
    pac = sys_proxy.get("AutoConfigURL", {})
    print(f"  ProxyEnable   = {en.get('value') if en.get('exists') else '(未设置)'}")
    print(f"  ProxyServer   = {srv.get('value') if srv.get('exists') else '(未设置)'}")
    print(f"  AutoConfigURL = {pac.get('value') if pac.get('exists') else '(未设置)'}")

    print("\n[Git 全局代理]")
    if has_git():
        for k in GIT_KEYS:
            val = git_get_global(k)
            print(f"  {k} = {val if val is not None else '(未设置)'}")
    else:
        print("  (未检测到 git)")

    print("\n[Git Bash ~/.bashrc]")
    bashrc = Path.home() / ".bashrc"
    if bashrc.exists():
        text = bashrc.read_text(encoding="utf-8", errors="replace")
        if BASHRC_START in text and BASHRC_END in text:
            m = re.search(rf"{re.escape(BASHRC_START)}[\s\S]*?{re.escape(BASHRC_END)}", text)
            if m:
                for line in m.group(0).splitlines():
                    if line.startswith("export "):
                        print(f"  {line}")
        else:
            print("  (未配置托管块)")
    else:
        print("  (~/.bashrc 不存在)")

    vmnet8 = detect_vmnet8_interfaces()
    print("\n[VMnet8 虚拟网卡（宿主机视角）]")
    if vmnet8:
        for iface in vmnet8:
            print(f"  {iface['alias']}: {iface['ip']} / 网段 {iface['subnet']}")
    else:
        print("  (未检测到 VMnet8 网卡，若在子机内属正常现象)")

    print(f"\n[防火墙入站规则: {DEFAULT_RULE_NAME}]")
    fw_rules = query_firewall_rules(DEFAULT_RULE_NAME)
    if fw_rules is None:
        print("  (读取失败，可能需要管理员权限)")
    elif not fw_rules:
        print("  (未找到同名规则)")
    else:
        for r in fw_rules:
            print(
                f"  Enabled={r['Enabled']}, Action={r['Action']}, Profile={r['Profile']}, "
                f"Port={r['Protocol']}/{','.join(str(x) for x in r['LocalPort'])}, "
                f"Remote={','.join(r['RemoteAddress'])}"
            )

    print("\n[备份文件]")
    for role in ("host", "guest"):
        p = backup_path(role)
        print(f"  {role:5s}: {p if p.exists() else '(无备份)'}")
    print("====================================================\n")


# ======================== 主业务流程 ========================


def resolve_host_params(
    ip_arg: Optional[str],
    subnet_arg: Optional[str],
    port_arg: Optional[int],
    rule_arg: Optional[str],
    interactive: bool,
) -> Tuple[Optional[str], str, int, str]:
    vmnet8 = detect_vmnet8_interfaces()
    default_ip = vmnet8[0]["ip"] if vmnet8 else "192.168.92.1"
    default_subnet = vmnet8[0]["subnet"] if vmnet8 else "192.168.92.0/24"
    default_port = port_arg or DEFAULT_PORT
    default_rule = rule_arg or DEFAULT_RULE_NAME

    if not interactive:
        ip = validate_ipv4(ip_arg) if ip_arg else default_ip
        subnet = (
            validate_subnet(subnet_arg)
            if subnet_arg
            else (
                vmnet8[0]["subnet"]
                if (vmnet8 and not ip_arg)
                else str(ipaddress.IPv4Interface(f"{ip}/24").network)
            )
        )
        return ip, subnet, default_port, default_rule

    if len(vmnet8) > 1:
        info("检测到多个 VMnet8 IPv4 地址：")
        for i, iface in enumerate(vmnet8, 1):
            print(f"  {i}. {iface['alias']} -> {iface['ip']} ({iface['subnet']})")

    while True:
        raw_ip = prompt_str("请输入宿主机 VMnet8 IPv4 地址", default_ip)
        try:
            ip = validate_ipv4(raw_ip)
            break
        except ValueError:
            err("IPv4 地址格式无效，请重新输入（例如 192.168.92.1）。")

    matched = next((x["subnet"] for x in vmnet8 if x["ip"] == ip), None)
    suggested_subnet = matched or str(ipaddress.IPv4Interface(f"{ip}/24").network)
    while True:
        raw_subnet = prompt_str("请输入允许访问的 VMnet8 网段 (CIDR)", suggested_subnet)
        try:
            subnet = validate_subnet(raw_subnet)
            break
        except ValueError:
            err("网段格式无效，请重新输入（例如 192.168.92.0/24）。")

    while True:
        raw_port = prompt_str("请输入 Clash Party 混合端口", str(default_port))
        try:
            port = validate_port(raw_port)
            break
        except ValueError as e:
            err(f"端口无效: {e}")

    rule_name = prompt_str("请输入防火墙入站规则名称", default_rule)
    return ip, subnet, port, rule_name


def resolve_guest_params(
    ip_arg: Optional[str],
    subnet_arg: Optional[str],
    port_arg: Optional[int],
    interactive: bool,
) -> Tuple[str, str, int]:
    guest_ip, guessed_host, guessed_subnet = detect_guest_network_guess()
    default_ip = ip_arg or guessed_host or "192.168.92.1"
    default_port = port_arg or DEFAULT_PORT

    if not interactive:
        ip = validate_ipv4(default_ip)
        subnet = (
            validate_subnet(subnet_arg)
            if subnet_arg
            else str(ipaddress.IPv4Interface(f"{ip}/24").network)
        )
        return ip, subnet, default_port

    if guest_ip:
        info(f"检测到当前子机 IPv4: {guest_ip}（推测宿主机 VMnet8 IP: {guessed_host}）")
    while True:
        raw_ip = prompt_str("请输入宿主机 VMnet8 IPv4 地址", default_ip)
        try:
            ip = validate_ipv4(raw_ip)
            break
        except ValueError:
            err("IPv4 地址格式无效，请重新输入（例如 192.168.92.1）。")

    suggested_subnet = (
        guessed_subnet
        if (guessed_host == ip and guessed_subnet)
        else str(ipaddress.IPv4Interface(f"{ip}/24").network)
    )
    while True:
        raw_subnet = prompt_str("请输入 NO_PROXY 排除的 VMnet8 网段", suggested_subnet)
        try:
            subnet = validate_subnet(raw_subnet)
            break
        except ValueError:
            err("网段格式无效，请重新输入（例如 192.168.92.0/24）。")

    while True:
        raw_port = prompt_str("请输入宿主机 Clash Party 混合端口", str(default_port))
        try:
            port = validate_port(raw_port)
            break
        except ValueError as e:
            err(f"端口无效: {e}")

    return ip, subnet, port


def apply_host(
    ip_arg: Optional[str] = None,
    subnet_arg: Optional[str] = None,
    port_arg: Optional[int] = None,
    rule_arg: Optional[str] = None,
    interactive: bool = True,
) -> None:
    print("\n--- 宿主机：启用 / 更新代理配置 ---")
    vmnet8_ip, subnet, port, rule_name = resolve_host_params(
        ip_arg, subnet_arg, port_arg, rule_arg, interactive
    )
    local_proxy_url = f"http://127.0.0.1:{port}"
    no_proxy = f"localhost,127.0.0.1,::1,{subnet}"

    bkp_file = backup_path("host")
    backup = load_backup("host", bkp_file)
    backup_user_env(backup)
    backup_git(backup)
    backup_bash(backup)
    save_backup("host", backup, bkp_file)

    apply_user_env(local_proxy_url, no_proxy)
    apply_git(local_proxy_url)
    apply_bash(local_proxy_url, no_proxy, backup)
    save_backup("host", backup, bkp_file)

    info("宿主机 Windows 系统代理保持原样（继续由 Clash Party 管理）。")

    if is_admin():
        apply_firewall_rule(rule_name, subnet, port, backup, bkp_file)
    else:
        warn("当前非管理员权限，修改防火墙规则需要 UAC 提权。")
        if not interactive or prompt_yes_no("是否弹出 UAC 以管理员身份更新防火墙规则？", True):
            fw_args = [
                "host",
                "firewall-apply",
                "--subnet",
                subnet,
                "--port",
                str(port),
                "--rule-name",
                rule_name,
                "--backup-file",
                str(bkp_file),
                "--pause",
            ]
            if relaunch_as_admin(fw_args):
                info("已在管理员窗口中执行防火墙更新，请查看弹出的窗口输出。")
            else:
                warn("未完成管理员提权，已跳过防火墙规则更新。")

    print("\n--- 宿主机连通性自检 ---")
    test_connectivity("127.0.0.1", port, "宿主机回环")
    if vmnet8_ip:
        test_connectivity(vmnet8_ip, port, "宿主机 VMnet8")

    info(f"原始备份路径: {bkp_file}")
    info("提示：请完全退出并重开 VS Code，以及重新打开 CMD / PowerShell / Git Bash 后生效。")


def apply_guest(
    ip_arg: Optional[str] = None,
    subnet_arg: Optional[str] = None,
    port_arg: Optional[int] = None,
    interactive: bool = True,
) -> None:
    print("\n--- 子机：启用 / 更新代理配置 ---")
    host_ip, subnet, port = resolve_guest_params(ip_arg, subnet_arg, port_arg, interactive)
    proxy_url = f"http://{host_ip}:{port}"
    no_proxy = f"localhost,127.0.0.1,::1,{subnet}"

    bkp_file = backup_path("guest")
    backup = load_backup("guest", bkp_file)
    backup_sys_proxy(backup)
    backup_user_env(backup)
    backup_git(backup)
    backup_bash(backup)
    save_backup("guest", backup, bkp_file)

    apply_sys_proxy(host_ip, port)
    apply_user_env(proxy_url, no_proxy)
    apply_git(proxy_url)
    apply_bash(proxy_url, no_proxy, backup)
    save_backup("guest", backup, bkp_file)

    print("\n--- 子机连通性自检 ---")
    test_connectivity(host_ip, port, "子机 -> 宿主机")

    info(f"原始备份路径: {bkp_file}")
    info("提示：请确保子机内的 Clash Party 已完全退出；重启浏览器、VS Code 与各终端后生效。")


def restore_host(interactive: bool = True) -> None:
    print("\n--- 宿主机：还原代理配置 ---")
    bkp_file = backup_path("host")
    backup = load_backup("host", bkp_file)
    if not backup:
        warn(f"未找到宿主机备份文件: {bkp_file}")
        if interactive and not prompt_yes_no(
            "是否直接清除环境变量 / Git / Git Bash 中的代理项（不动防火墙）？", False
        ):
            info("已取消。")
            return
        restore_user_env({})
        restore_git({})
        restore_bash({})
        return

    restore_user_env(backup)
    restore_git(backup)
    restore_bash(backup)
    for key in ("env", "git", "bash"):
        backup.pop(key, None)

    fw = backup.get("firewall", {})
    if fw.get("touched"):
        if is_admin():
            if restore_firewall_rule(backup):
                backup.pop("firewall", None)
                delete_backup("host", bkp_file)
                ok("宿主机全部配置已还原，备份文件已清理。")
                return
            save_backup("host", backup, bkp_file)
        else:
            save_backup("host", backup, bkp_file)
            warn("备份中包含防火墙规则改动，需要管理员权限才能还原防火墙。")
            if not interactive or prompt_yes_no("是否弹出 UAC 以管理员身份还原防火墙规则？", True):
                fw_args = [
                    "host",
                    "firewall-restore",
                    "--backup-file",
                    str(bkp_file),
                    "--pause",
                ]
                if relaunch_as_admin(fw_args):
                    info("已在管理员窗口中执行防火墙还原，完成后备份文件会自动清理。")
                else:
                    warn("未完成管理员提权；环境变量/Git/Git Bash 已还原，防火墙仍待稍后还原。")
            return

    delete_backup("host", bkp_file)
    ok("宿主机全部配置已还原，备份文件已清理。")


def restore_guest(interactive: bool = True) -> None:
    print("\n--- 子机：还原代理配置 ---")
    bkp_file = backup_path("guest")
    backup = load_backup("guest", bkp_file)
    if not backup:
        warn(f"未找到子机备份文件: {bkp_file}")
        if interactive and not prompt_yes_no(
            "是否直接关闭系统代理并清除环境变量 / Git / Git Bash 中的代理项？", False
        ):
            info("已取消。")
            return

    restore_sys_proxy(backup)
    restore_user_env(backup)
    restore_git(backup)
    restore_bash(backup)
    delete_backup("guest", bkp_file)
    ok("子机全部配置已还原，备份文件已清理。")


def interactive_menu() -> None:
    while True:
        print(
            "\n================ VMware 代理配置管理工具 ================\n"
            "  [1] 宿主机：启用 / 更新代理配置（含 IP 变更）\n"
            "  [2] 子机  ：启用 / 更新代理配置（含 IP 变更）\n"
            "  [3] 宿主机：还原为初始配置\n"
            "  [4] 子机  ：还原为初始配置\n"
            "  [5] 查看当前代理与网络状态\n"
            "  [6] 测试代理连通性\n"
            "  [0] 退出\n"
            "========================================================="
        )
        choice = input("请选择操作编号: ").strip()
        try:
            if choice == "1":
                apply_host(interactive=True)
            elif choice == "2":
                apply_guest(interactive=True)
            elif choice == "3":
                restore_host(interactive=True)
            elif choice == "4":
                restore_guest(interactive=True)
            elif choice == "5":
                show_status()
            elif choice == "6":
                raw_ip = prompt_str("请输入待测试代理 IP（宿主机可填 127.0.0.1，子机填 VMnet8 IP）", "192.168.92.1")
                raw_port = prompt_str("请输入代理端口", str(DEFAULT_PORT))
                test_connectivity(validate_ipv4(raw_ip), validate_port(raw_port), "手动测试")
            elif choice == "0":
                break
            else:
                warn("无效选项，请输入 0～6。")
        except Exception as e:
            err(f"执行出错: {e}")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="VMware 宿主机/子机代理一键配置与还原工具")
    sub = parser.add_subparsers(dest="cmd")

    sub.add_parser("status", help="查看当前状态")

    p_host = sub.add_parser("host", help="宿主机操作")
    p_host_sub = p_host.add_subparsers(dest="action")

    ha = p_host_sub.add_parser("apply", help="宿主机启用/更新")
    ha.add_argument("--ip")
    ha.add_argument("--subnet")
    ha.add_argument("--port", type=int)
    ha.add_argument("--rule-name")
    ha.add_argument("--pause", action="store_true")

    hr = p_host_sub.add_parser("restore", help="宿主机还原")
    hr.add_argument("--pause", action="store_true")

    hfa = p_host_sub.add_parser("firewall-apply", help="内部提权用：更新防火墙")
    hfa.add_argument("--subnet", required=True)
    hfa.add_argument("--port", type=int, required=True)
    hfa.add_argument("--rule-name", required=True)
    hfa.add_argument("--backup-file", required=True)
    hfa.add_argument("--pause", action="store_true")

    hfr = p_host_sub.add_parser("firewall-restore", help="内部提权用：还原防火墙")
    hfr.add_argument("--backup-file", required=True)
    hfr.add_argument("--pause", action="store_true")

    p_guest = sub.add_parser("guest", help="子机操作")
    p_guest_sub = p_guest.add_subparsers(dest="action")

    ga = p_guest_sub.add_parser("apply", help="子机启用/更新")
    ga.add_argument("--ip")
    ga.add_argument("--subnet")
    ga.add_argument("--port", type=int)
    ga.add_argument("--pause", action="store_true")

    gr = p_guest_sub.add_parser("restore", help="子机还原")
    gr.add_argument("--pause", action="store_true")

    return parser


def main() -> None:
    parser = build_parser()
    args = parser.parse_args()

    if not args.cmd:
        interactive_menu()
        return

    try:
        if args.cmd == "status":
            show_status()
        elif args.cmd == "host":
            if args.action == "apply":
                apply_host(args.ip, args.subnet, args.port, args.rule_name, interactive=False)
            elif args.action == "restore":
                restore_host(interactive=False)
            elif args.action == "firewall-apply":
                bkp_file = Path(args.backup_file)
                backup = load_backup("host", bkp_file)
                apply_firewall_rule(args.rule_name, args.subnet, args.port, backup, bkp_file)
            elif args.action == "firewall-restore":
                bkp_file = Path(args.backup_file)
                backup = load_backup("host", bkp_file)
                if restore_firewall_rule(backup):
                    backup.pop("firewall", None)
                    if not backup:
                        delete_backup("host", bkp_file)
                    else:
                        save_backup("host", backup, bkp_file)
            else:
                parser.print_help()
        elif args.cmd == "guest":
            if args.action == "apply":
                apply_guest(args.ip, args.subnet, args.port, interactive=False)
            elif args.action == "restore":
                restore_guest(interactive=False)
            else:
                parser.print_help()
    except Exception as e:
        err(f"执行出错: {e}")
    finally:
        if getattr(args, "pause", False):
            input("\n按回车键关闭此窗口...")


if __name__ == "__main__":
    main()