#!/bin/bash
set -euo pipefail

echo "=== Claude Usage Widget - Setup ==="
echo ""

# Check for Xcode
if ! xcode-select -p &>/dev/null; then
    echo "Error: Xcode command-line tools not found."
    echo "Install with: xcode-select --install"
    exit 1
fi

# Check for xcodegen
if ! command -v xcodegen &>/dev/null; then
    echo "xcodegen not found. Installing via Homebrew..."
    if ! command -v brew &>/dev/null; then
        echo "Error: Homebrew not found. Install it from https://brew.sh"
        echo "Then run: brew install xcodegen"
        exit 1
    fi
    brew install xcodegen
fi

cd "$(dirname "$0")"

echo "Generating Xcode project..."
xcodegen generate

echo ""
echo "=== Setup Complete ==="
echo ""
echo "Next steps:"
echo "  1. Open ClaudeUsageWidget.xcodeproj in Xcode"
echo "  2. Select your Team in Signing & Capabilities for both targets"
echo "  3. Build & Run the ClaudeUsageApp scheme"
echo "  4. In the app, go to Settings (Cmd+,) and enter your Admin API key"
echo "  5. Add the widget: right-click desktop > Edit Widgets > search 'Claude Usage'"
echo ""
echo "To get an Admin API key:"
echo "  Visit https://console.anthropic.com/settings/admin-keys"
echo ""
