#!/bin/bash
set -e
swift build -c release 2>&1
echo "Launching..."
.build/release/AIUsageMonitor
