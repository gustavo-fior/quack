#!/bin/sh
# Builds build/Quack.dmg: Quack.app next to an Applications shortcut.
set -e
cd "$(dirname "$0")/.."

# A non-empty identity ("-" is ad hoc) keeps build-app.sh from resetting the
# Input Monitoring grant of the copy installed on this Mac.
QUACK_SIGN_IDENTITY="${QUACK_SIGN_IDENTITY:--}" ./scripts/build-app.sh

DMG=build/Quack.dmg
STAGE=build/dmg

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R build/Quack.app "$STAGE/Quack.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname Quack -srcfolder "$STAGE" -format UDZO -ov "$DMG" >/dev/null
rm -rf "$STAGE"

echo "Built $DMG"
