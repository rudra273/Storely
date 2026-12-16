"""Run a Storely integration test in a separate Android app on a USB device.

Use a disposable local API and Mailpit, with adb reverse already configured.
Example: python3 scripts/test_phone_sync.py SERIAL sync_feed_on_device CA.crt fixture.json
The fixture contains disposable NATIVE_TEST_EMAIL, NATIVE_TEST_PASSWORD and
NATIVE_TEST_SHOP. Omit it for cloud_on_device against a free account stack.
"""
import argparse
import base64
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QA = "com.storely.syncqa16"
TESTS = ("cloud_on_device", "sync_feed_on_device", "native_sale_sync",
         "native_sale_reconciliation", "native_billing_commands")


def prepare(dst):
    for name in ("pubspec.yaml", "pubspec.lock", ".metadata", "l10n.yaml"):
        shutil.copyfile(ROOT / name, dst / name)
    for name in ("android", "lib", "assets", "integration_test"):
        shutil.copytree(ROOT / name, dst / name, ignore=shutil.ignore_patterns(
            ".gradle", ".kotlin", ".cxx", "build", "key.properties", "*.p12", "*.jks",
            "*.keystore", "google-services.json",
        ))
    # Flutter can use namespace for cleanup even if the APK has another ID.
    gradle = dst / "android/app/build.gradle.kts"
    config = gradle.read_text()
    for field in ("namespace", "applicationId"):
        original = f'{field} = "com.storely"'
        if config.count(original) != 1:
            raise RuntimeError(f"Cannot safely isolate Android {field}")
        config = config.replace(original, f'{field} = "{QA}"')
    gradle.write_text(config)
    main = dst / "android/app/src/main"
    manifest = main / "AndroidManifest.xml"
    xml = manifest.read_text()
    if 'package="' in xml or 'android:name=".MainActivity"' not in xml:
        raise RuntimeError("Check manifest package and activity before testing")
    manifest.write_text(xml.replace('android:label="Storely"', 'android:label="Storely Sync QA"'))
    for kt in (main / "kotlin/com/storely").glob("*.kt"):
        kt.write_text(kt.read_text().replace("package com.storely\n", f"package {QA}\n"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("serial")
    parser.add_argument("test", choices=TESTS)
    parser.add_argument("ca", type=Path)
    parser.add_argument("fixture", nargs="?", type=Path)
    args = parser.parse_args()
    defines = {}
    if args.test != "cloud_on_device":
        if not args.fixture:
            parser.error("Supply a disposable premium fixture")
        source = json.loads(args.fixture.read_text())
        defines = {k: source[k] for k in (
            "NATIVE_TEST_EMAIL", "NATIVE_TEST_SHOP", "NATIVE_TEST_PASSWORD")}
        if not defines["NATIVE_TEST_EMAIL"].startswith("first-invoice-"):
            parser.error("Expected a disposable first-invoice account")
    defines.update(STORELY_API_URL="https://localhost:18443",
                   STORELY_MAIL_URL="http://127.0.0.1:18025",
                   STORELY_DEV_CA_B64=base64.b64encode(args.ca.read_bytes()).decode())
    with tempfile.TemporaryDirectory(prefix="storely-phone-") as folder:
        dst = Path(folder)
        prepare(dst)
        (dst / "qa.json").write_text(json.dumps(defines))
        subprocess.run(["flutter", "pub", "get", "--offline"], cwd=dst, check=True)
        subprocess.run(["flutter", "test", "--no-uninstall", "--no-pub",
                        "--reporter", "expanded", "-d", args.serial,
                        "--dart-define-from-file=qa.json",
                        f"integration_test/{args.test}_test.dart"], cwd=dst, check=True)


if __name__ == "__main__":
    main()
