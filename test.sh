#!/bin/sh
# Builds and runs the model tests (Sources/Model.swift against Tests/fixtures).
set -eu
cd "$(dirname "$0")"
mkdir -p build
swiftc -o build/model-tests Sources/Model.swift Tests/main.swift
build/model-tests Tests/fixtures
