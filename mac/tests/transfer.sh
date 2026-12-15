#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
mkdir -p .build
swiftc mac/DiscordTransfer.swift mac/tests/main.swift -o .build/transfer-sender
swiftc mac/tests/receiver/main.swift -o .build/transfer-receiver
.build/transfer-receiver README.md build.sh &
pid=$!
sleep 1
.build/transfer-sender "$pid" mac/README.md mac/build.sh
wait "$pid"
