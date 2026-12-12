#!/usr/bin/env python3
"""T69: fail if a Supabase secret key appears in the repo or build outputs.

Looks for real keys, not the words: new-style secret keys (sb_secret_...)
and JWTs whose payload says role=service_role. The app's own guard code
mentions those words, which is fine.

Usage: python3 tool/check_no_secrets.py [paths...]   (default: lib build web)
"""
import base64
import json
import os
import re
import sys

# Real keys have a long random tail that includes digits.
SECRET_KEY = re.compile(rb"sb_secret_(?=[A-Za-z_\-]*[0-9])[A-Za-z0-9_\-]{24,}")
JWT = re.compile(rb"eyJ[A-Za-z0-9_\-]{10,}\.(eyJ[A-Za-z0-9_\-]{10,})\.[A-Za-z0-9_\-]{10,}")
# test_cache holds compiled test kernels, not app artifacts.
SKIP_DIRS = {".git", ".dart_tool", "node_modules", "test_cache"}


def jwt_role(payload: bytes):
    try:
        pad = b"=" * (-len(payload) % 4)
        return json.loads(base64.urlsafe_b64decode(payload + pad)).get("role")
    except Exception:  # noqa: BLE001 - not a JWT, ignore
        return None


def scan(path):
    found = []
    for root, dirs, files in os.walk(path):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            full = os.path.join(root, name)
            try:
                data = open(full, "rb").read()
            except OSError:
                continue
            if SECRET_KEY.search(data):
                found.append((full, "sb_secret_ key"))
            for m in JWT.finditer(data):
                if jwt_role(m.group(1)) == "service_role":
                    found.append((full, "service_role JWT"))
    return found


def main():
    paths = sys.argv[1:] or ["lib", "build", "web", "env", "android", "ios"]
    problems = [p for path in paths if os.path.exists(path) for p in scan(path)]
    for file, kind in problems:
        print(f"SECRET FOUND: {kind} in {file}")
    if problems:
        sys.exit(1)
    print(f"No Supabase secret keys found in: {', '.join(p for p in paths if os.path.exists(p))}")


if __name__ == "__main__":
    main()
