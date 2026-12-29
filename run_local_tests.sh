#!/usr/bin/env bash
# Local test runner for habba-app: injects APPWRITE_API_KEY from the
# untracked local key file, then runs flutter test with pass-through args.
cd "$(dirname "$0")" || exit 1
KEY=$(tr -d '\r\n' < appwrite_key.txt)
D:/Hermes/Tooling/flutter/bin/flutter test --dart-define=APPWRITE_API_KEY="$KEY" "$@"
