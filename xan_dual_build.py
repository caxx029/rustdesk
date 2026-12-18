#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""XAN1Desk: 一次构建两个 Windows exe（被控端 / 控制端）。

由 .github/workflows/build-xan-release.yml 在 windows-2022 runner 上调用。
关键点：两次独立子进程运行 build.py，分别注入 XAN_BUILD_MODE=controlled /
controller。build.py 在模块加载时读取该环境变量生成 --dart-define，因此
两个 exe 各自把正确的 XAN_MODE 编入 Flutter AOT 产物（不是简单改文件名）。

产物:
  SignOutput/XAN1Desk-被控端.exe
  SignOutput/XAN1Desk-控制端.exe
"""
import hashlib
import os
import shutil
import subprocess
import sys
import urllib.request
import zipfile

# Windows runner 默认 stdout 编码 cp1252，print 中文会抛 UnicodeEncodeError。
# 强制脚本自身输出为 UTF-8，避免构建刚开始就因中文日志崩溃。
try:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    sys.stderr.reconfigure(encoding="utf-8", errors="backslashreplace")
except Exception:
    pass

ROOT = os.path.dirname(os.path.abspath(__file__))
APP_DIR = os.path.join(ROOT, "rustdesk")
SIGN_OUT = os.path.join(ROOT, "SignOutput")
PACKER = os.path.join(ROOT, "target", "release", "rustdesk-portable-packer.exe")
REL_SRC = os.path.join(ROOT, "flutter", "build", "windows", "x64", "runner", "Release")

USB_URL = "https://github.com/rustdesk-org/rdev/releases/download/usbmmidd_v2/usbmmidd_v2.zip"
USB_SHA = "629b51e9944762bae73948171c65d09a79595cf4c771a82ebc003fbba5b24f51"
DRIVER_URL = "https://github.com/rustdesk/hbb_common/releases/download/driver/rustdesk_printer_driver_v4-1.4.zip"
DRIVER_SHA = "c4cf4d3b48c4d9079b243edc43bb1db03b076282bc259c9f49883e9db20fa8b5"
ADAPTER_URL = "https://github.com/rustdesk/hbb_common/releases/download/driver/printer_driver_adapter.zip"
ADAPTER_SHA = "e90e5d52c8807b4c6293c78a52479338715e0bf396b1b34802777b8c452e6781"


def log(*args):
    print("[XAN]", *args, flush=True)


def run(cmd, cwd=ROOT, env=None):
    e = os.environ.copy()
    e.setdefault("PYTHONIOENCODING", "utf-8")
    if env:
        e.update(env)
    log("RUN:", cmd, "| cwd:", cwd)
    r = subprocess.run(cmd, shell=True, cwd=cwd, env=e)
    if r.returncode != 0:
        raise SystemExit("命令失败(%d): %s" % (r.returncode, cmd))


def download(name, url, sha256):
    dst = os.path.join(ROOT, name)
    if os.path.exists(dst):
        h = hashlib.sha256(open(dst, "rb").read()).hexdigest()
        if h == sha256:
            log("已存在并校验通过:", name)
            return dst
    log("下载:", name)
    urllib.request.urlretrieve(url, dst)
    h = hashlib.sha256(open(dst, "rb").read()).hexdigest()
    if h != sha256:
        raise SystemExit("SHA256 不匹配 %s: %s" % (name, h))
    return dst


def prepare_assets():
    """下载并解开虚拟显示器 / 打印机驱动，供每次打包复用。"""
    # 虚拟显示器
    usb = download("usbmmidd_v2.zip", USB_URL, USB_SHA)
    usbd = os.path.join(ROOT, "usbmmidd_v2")
    if os.path.isdir(usbd):
        shutil.rmtree(usbd)
    with zipfile.ZipFile(usb) as z:
        z.extractall(ROOT)
    shutil.rmtree(os.path.join(usbd, "Win32"), ignore_errors=True)
    for f in ("deviceinstaller64.exe", "deviceinstaller.exe", "usbmmidd.bat"):
        p = os.path.join(usbd, f)
        if os.path.exists(p):
            os.remove(p)

    # 打印机驱动
    drv = download("rustdesk_printer_driver_v4-1.4.zip", DRIVER_URL, DRIVER_SHA)
    adp = download("printer_driver_adapter.zip", ADAPTER_URL, ADAPTER_SHA)
    drvd = os.path.join(ROOT, "rustdesk_printer_driver_v4-1.4")
    if os.path.isdir(drvd):
        shutil.rmtree(drvd)
    with zipfile.ZipFile(drv) as z:
        z.extractall(ROOT)
    adp_dll = os.path.join(ROOT, "printer_driver_adapter.dll")
    if not os.path.exists(adp_dll):
        with zipfile.ZipFile(adp) as z:
            z.extractall(ROOT)


def clean_flutter_build():
    """清除 Flutter Windows 构建缓存，保证 dart-define 变化触发完整重编。

    dart-define 虽参与编译常量，但增量缓存可能复用旧 AOT；彻底删除 build
    目录可确保第二版 UI 真正按新的 XAN_MODE 编译（根治"exe UI 不变"隐患）。
    """
    win_build = os.path.join(ROOT, "flutter", "build", "windows")
    dart_tool = os.path.join(ROOT, "flutter", ".dart_tool", "flutter_build")
    for d in (win_build, dart_tool):
        if os.path.isdir(d):
            log("清理缓存:", d)
            shutil.rmtree(d, ignore_errors=True)


def build_one(mode, exe_name):
    """完整构建单个版本并打包成自解压 exe。"""
    log("=" * 60)
    log("构建版本:", mode, "->", exe_name)
    log("=" * 60)

    # 强制干净构建：确保本版的 dart-define 真正编入产物
    clean_flutter_build()

    # 独立进程注入 XAN_BUILD_MODE -> build.py 生成对应 --dart-define
    run("python3 build.py --portable --flutter --skip-portable-pack --hwcodec --vram",
        env={"XAN_BUILD_MODE": mode})

    if not os.path.isdir(REL_SRC):
        raise SystemExit("未找到 Flutter 产物目录: " + REL_SRC)

    # Flutter 产物 -> rustdesk 目录
    if os.path.isdir(APP_DIR):
        shutil.rmtree(APP_DIR)
    shutil.move(REL_SRC, APP_DIR)

    # 辅助资源
    shutil.copytree(os.path.join(ROOT, "usbmmidd_v2"), os.path.join(APP_DIR, "usbmmidd_v2"))
    os.makedirs(os.path.join(APP_DIR, "drivers"), exist_ok=True)
    shutil.copytree(os.path.join(ROOT, "rustdesk_printer_driver_v4-1.4"),
                    os.path.join(APP_DIR, "drivers", "RustDeskPrinterDriver"))
    shutil.copy2(os.path.join(ROOT, "printer_driver_adapter.dll"), APP_DIR)

    # RustDeskTempTopMostWindow (由 workflow 下载到 topmost_stage)
    stage = os.path.join(ROOT, "topmost_stage")
    if os.path.isdir(stage):
        for item in os.listdir(stage):
            s = os.path.join(stage, item)
            d = os.path.join(APP_DIR, item)
            if os.path.isdir(s):
                if os.path.exists(d):
                    shutil.rmtree(d)
                shutil.copytree(s, d)
            else:
                shutil.copy2(s, d)

    # 打包自解压 exe
    run("python3 ./generate.py -f ../../rustdesk/ -o . -e ../../rustdesk/rustdesk.exe",
        cwd=os.path.join(ROOT, "libs", "portable"))
    if not os.path.exists(PACKER):
        raise SystemExit("未找到 packer: " + PACKER)

    os.makedirs(SIGN_OUT, exist_ok=True)
    dst = os.path.join(SIGN_OUT, exe_name)
    shutil.move(PACKER, dst)
    log("产出:", dst, os.path.getsize(dst), "bytes")


def main():
    os.chdir(ROOT)
    prepare_assets()
    build_one("controlled", "XAN1Desk-被控端.exe")
    build_one("controller", "XAN1Desk-控制端.exe")
    log("全部完成。产物目录:", SIGN_OUT)
    for f in sorted(os.listdir(SIGN_OUT)):
        log("  -", f, os.path.getsize(os.path.join(SIGN_OUT, f)), "bytes")


if __name__ == "__main__":
    main()
