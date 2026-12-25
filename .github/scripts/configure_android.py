#!/usr/bin/env python3
import os
import re
import sys
from pathlib import Path

APP_LABEL = os.environ.get("APP_LABEL", "حساب العدادات")
APP_ID = os.environ.get("APP_ID", "com.ebrahimnooh.countcounters")
HAS_SIGNING = os.environ.get("HAS_SIGNING", "false").lower() == "true"


def patch_manifest(manifest_path: Path) -> None:
    if not manifest_path.exists():
        print(f"Manifest not found: {manifest_path}")
        return
    text = manifest_path.read_text(encoding="utf-8")
    new_text, count = re.subn(
        r'android:label="[^"]*"',
        f'android:label="{APP_LABEL}"',
        text,
        count=1,
    )
    if count > 0:
        manifest_path.write_text(new_text, encoding="utf-8")
        print(f"Updated android:label to '{APP_LABEL}' in {manifest_path}")
    else:
        print(f"Warning: android:label not found in {manifest_path}")


def patch_groovy_gradle(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    text = re.sub(
        r'(applicationId\s*=?\s*)"[^"]+"',
        rf'\1"{APP_ID}"',
        text,
        count=1,
    )
    if HAS_SIGNING and "signingConfigs {" not in text:
        signing_block = """
    signingConfigs {
        release {
            def storeFilePath = System.getenv("KEYSTORE_FILE")
            if (storeFilePath != null && file(storeFilePath).exists()) {
                storeFile file(storeFilePath)
                storePassword System.getenv("KEYSTORE_PASSWORD")
                keyAlias System.getenv("KEY_ALIAS")
                keyPassword System.getenv("KEY_PASSWORD")
            }
        }
    }
"""
        text = re.sub(
            r'(\n\s*buildTypes\s*\{)',
            signing_block + r'\1',
            text,
            count=1,
        )
        text = re.sub(
            r'(signingConfig\s*=?\s*)signingConfigs\.debug',
            r'\1signingConfigs.release',
            text,
        )
        print(f"Configured RELEASE signing in Groovy {path}")
    else:
        print(f"Updated applicationId in Groovy {path} (signing active: {HAS_SIGNING})")
    path.write_text(text, encoding="utf-8")


def patch_kotlin_gradle(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    text = re.sub(
        r'(applicationId\s*=\s*)"[^"]+"',
        rf'\1"{APP_ID}"',
        text,
        count=1,
    )
    if HAS_SIGNING and "signingConfigs {" not in text:
        signing_block = """
    signingConfigs {
        create("release") {
            val storeFilePath = System.getenv("KEYSTORE_FILE")
            if (!storeFilePath.isNullOrBlank() && file(storeFilePath).exists()) {
                storeFile = file(storeFilePath)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }
"""
        text = re.sub(
            r'(\n\s*buildTypes\s*\{)',
            signing_block + r'\1',
            text,
            count=1,
        )
        text = re.sub(
            r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
            'signingConfig = signingConfigs.getByName("release")',
            text,
        )
        print(f"Configured RELEASE signing in Kotlin DSL {path}")
    else:
        print(f"Updated applicationId in Kotlin DSL {path} (signing active: {HAS_SIGNING})")
    path.write_text(text, encoding="utf-8")


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
    patch_manifest(root / "android/app/src/main/AndroidManifest.xml")

    kts = root / "android/app/build.gradle.kts"
    groovy = root / "android/app/build.gradle"
    if kts.exists():
        patch_kotlin_gradle(kts)
    elif groovy.exists():
        patch_groovy_gradle(groovy)
    else:
        print("Error: neither build.gradle nor build.gradle.kts found!", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
