"""建置每一版要發布的兩個 APK，並檢查內容：不含語言模型的與內含預設語言模型的。

  OneLeaf-<版本>.apk             不含模型（約 70 MB），安裝後到「設定 → 語言模型」匯入
  OneLeaf-<版本>-with-model.apk  內含預設模型（約 600 MB），第一次啟動時自動複製到 App 的文件目錄

兩個 APK 的程式、套件名稱與版本號都相同，可以互相覆蓋安裝；差別只有 assets/models 裡有沒有 GGUF
（android/app/build.gradle.kts 的 bundledModel）。內含的一定是 App 的預設模型（lib/app_settings.dart 的
DevParams.llmModel），檔名、大小與 SHA-256 要和 lib/llm_models.dart 的清單一致，App 才認得。

用法（在 APP 根目錄執行，約 10 分鐘）：
  python tools/release/build_apks.py [--model <GGUF 路徑>] [--out <輸出資料夾>] [--allow-debug-signing]

沒有指定 --model 時，在 tools/sft/runs 底下找檔名與預設模型相同的檔案。

0.10.0 起發布用的 APK 以正式金鑰簽章：需要 android/key.properties（不進版控），建完以 apksigner 確認兩個 APK 的
憑證 SHA-256 等於 tools/release/release_cert.sha256，並以 aapt2 確認套件名稱、版本號一致，原生函式庫只有
arm64-v8a。沒有金鑰的人加 --allow-debug-signing：以 debug 金鑰建置、略過憑證檢查，檔名加 -debugsigned（不能發布）。
"""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(__file__).resolve().parents[2]
BUILT_APK = ROOT / "build/app/outputs/flutter-apk/app-release.apk"

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("--model", type=Path, help="要內含的 GGUF（預設：tools/sft/runs 底下的預設模型檔）")
parser.add_argument("--out", type=Path, default=ROOT / "build/release", help="輸出資料夾（預設 build/release）")
parser.add_argument("--allow-debug-signing", action="store_true",
                    help="沒有正式金鑰時以 debug 金鑰建置，略過憑證檢查（檔名加 -debugsigned，不能發布）")
args = parser.parse_args()

PACKAGE = "tw.oneleaf.app"
RELEASE_CERT = (ROOT / "tools/release/release_cert.sha256").read_text("utf-8").split()[0].lower()
if not args.allow_debug_signing and not (ROOT / "android/key.properties").is_file():
    sys.exit("找不到 android/key.properties（正式金鑰）。沒有金鑰時加 --allow-debug-signing 以 debug 金鑰建置")


def build_tool(name):
    """Android SDK build-tools 裡最新版的工具（apksigner.bat、aapt2.exe）"""
    sdk = Path(os.environ.get("ANDROID_HOME") or Path(os.environ.get("LOCALAPPDATA", "")) / "Android/Sdk")
    versions = sorted((sdk / "build-tools").glob("*"), key=lambda d: [int(x) for x in re.findall(r"\d+", d.name)])
    for d in reversed(versions):
        for candidate in (d / name, d / f"{name}.bat", d / f"{name}.exe"):
            if candidate.is_file():
                return candidate
    sys.exit(f"在 {sdk / 'build-tools'} 找不到 {name}，請設定 ANDROID_HOME")


def tool_env():
    """apksigner 需要 Java：沒有 JAVA_HOME 時用 Android Studio 內附的 JBR"""
    env = dict(os.environ)
    if not env.get("JAVA_HOME"):
        jbr = Path(r"C:\Program Files\Android\Android Studio\jbr")
        if not (jbr / "bin").is_dir():
            sys.exit("找不到 Java：請設定 JAVA_HOME（或安裝 Android Studio）")
        env["JAVA_HOME"] = str(jbr)
        env["PATH"] = str(jbr / "bin") + os.pathsep + env.get("PATH", "")
    return env


def signer_sha256(apk):
    out = subprocess.run([build_tool("apksigner"), "verify", "--print-certs", apk],
                         capture_output=True, text=True, encoding="utf-8", errors="replace", env=tool_env())
    if out.returncode:
        sys.exit(f"{apk.name} 簽章驗證失敗：{out.stderr.strip()}")
    return re.findall(r"certificate SHA-256 digest: ([0-9a-f]{64})", out.stdout)


def badging(apk):
    out = subprocess.run([build_tool("aapt2"), "dump", "badging", apk],
                         capture_output=True, text=True, encoding="utf-8", errors="replace", check=True)
    m = re.search(r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", out.stdout)
    return m[1], int(m[2]), m[3]


def native_abis(apk):
    with zipfile.ZipFile(apk) as z:
        return sorted({n.split("/")[1] for n in z.namelist() if n.startswith("lib/") and n.count("/") >= 2})


def sha256(stream):
    digest = hashlib.sha256()
    while chunk := stream.read(1 << 20):
        digest.update(chunk)
    return digest.hexdigest()


def default_model():
    """App 的預設模型：(檔名, SHA-256, 大小)，直接從 Dart 原始碼讀，不另外抄一份"""
    name = re.search(r"this\.llmModel = LlmModel\.(\w+)", (ROOT / "lib/app_settings.dart").read_text("utf-8"))[1]
    entry = re.search(
        name + r"\(\s*'([^']+\.gguf)',\s*'[^']*',\s*'[^']*',\s*'([0-9a-f]{64})',\s*(\d+),",
        (ROOT / "lib/llm_models.dart").read_text("utf-8"),
    )
    return entry[1], entry[2], int(entry[3])


def build(out, *extra):
    # --no-tree-shake-icons：開發機的 Smart App Control 會擋 Flutter 的 font-subset.exe，0.8.9 起的 APK 都這樣建置
    subprocess.run(
        [shutil.which("flutter"), "build", "apk", "--release", "--no-tree-shake-icons", *extra],
        cwd=ROOT, check=True,
    )
    shutil.copyfile(BUILT_APK, out)


def bundled_models(apk):
    with zipfile.ZipFile(apk) as z:
        return [i for i in z.infolist() if i.filename.endswith(".gguf")]


version, build_number = re.search(r"^version: ([\d.]+)\+(\d+)", (ROOT / "pubspec.yaml").read_text("utf-8"), re.M).groups()
file_name, expected_sha, expected_bytes = default_model()

model = args.model or next(iter(sorted((ROOT / "tools/sft/runs").rglob(file_name))), None)
if model is None or not model.is_file():
    sys.exit(f"找不到預設模型檔 {file_name}，請以 --model 指定")
model = model.resolve()
with open(model, "rb") as f:
    if (model.name, model.stat().st_size, sha256(f)) != (file_name, expected_bytes, expected_sha):
        sys.exit(f"{model} 不是 App 的預設模型 {file_name}（檔名、大小或 SHA-256 不符）")

args.out.mkdir(parents=True, exist_ok=True)
suffix = "-debugsigned" if args.allow_debug_signing else ""
plain = args.out / f"OneLeaf-{version}{suffix}.apk"
with_model = args.out / f"OneLeaf-{version}-with-model{suffix}.apk"

print(f"=== App {version}：不含模型 ===", flush=True)
build(plain)
print(f"=== App {version}：內含 {file_name} ===", flush=True)
build(with_model, "-P", f"bundledModel={model}")

# 兩個 APK 是否真的一個沒有模型、一個有而且內容正確
if bundled_models(plain):
    sys.exit(f"{plain.name} 不應該含有模型檔")
entries = bundled_models(with_model)
if [e.filename for e in entries] != [f"assets/models/{file_name}"]:
    sys.exit(f"{with_model.name} 內含的模型檔不對：{[e.filename for e in entries]}")
if entries[0].compress_type != zipfile.ZIP_STORED:
    sys.exit(f"{with_model.name} 的模型檔被壓縮了，App 會取不到檔案長度（build.gradle.kts 的 noCompress）")
with zipfile.ZipFile(with_model) as z, z.open(entries[0]) as f:
    if sha256(f) != expected_sha:
        sys.exit(f"{with_model.name} 內含的模型檔 SHA-256 不符")

# 簽章、套件名稱、版本號與原生函式庫
for apk in (plain, with_model):
    if badging(apk) != (PACKAGE, int(build_number), version):
        sys.exit(f"{apk.name} 的套件或版本不對：{badging(apk)}，應為 {(PACKAGE, int(build_number), version)}")
    if native_abis(apk) != ["arm64-v8a"]:
        sys.exit(f"{apk.name} 的原生函式庫不是只有 arm64-v8a：{native_abis(apk)}")
    certs = signer_sha256(apk)
    if not args.allow_debug_signing and certs != [RELEASE_CERT]:
        sys.exit(f"{apk.name} 不是用正式金鑰簽章：{certs}，應為 {RELEASE_CERT}")
signing = "debug 金鑰（不能發布）" if args.allow_debug_signing else f"正式金鑰 {RELEASE_CERT[:16]}…"

print(f"\nApp {version}（{build_number}，{PACKAGE}，{signing}；內含模型 {file_name}，SHA-256 {expected_sha}）")
for apk in (plain, with_model):
    with open(apk, "rb") as f:
        print(f"{apk}\n  {apk.stat().st_size / 1e6:.1f} MB　SHA-256 {sha256(f)}")
