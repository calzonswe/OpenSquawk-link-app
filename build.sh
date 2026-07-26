#!/usr/bin/env bash
# Build the clickable app for Linux. Just run: ./build.sh
set -e
cd "$(dirname "$0")"
python3 build.py
