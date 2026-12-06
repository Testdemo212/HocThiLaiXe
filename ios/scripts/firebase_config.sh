#!/bin/sh
# Xcode build phase "Firebase config" (Runner target, after Resources).
#
# 1. Copies Runner/GoogleService-Info.plist into the app if the file exists.
#    Without it the build still succeeds: lib/main.dart catches the failed
#    Firebase.initializeApp(), so lessons and practice work offline and only
#    sign-in / online rooms report that they are not ready (same behaviour as
#    Android without google-services.json).
# 2. Adds the URL schemes Google sign-in needs to return to the app
#    (REVERSED_CLIENT_ID and the encoded GOOGLE_APP_ID), read from that file,
#    so nobody has to edit Info.plist by hand when the Firebase file changes.
set -e
SRC="${SRCROOT}/Runner/GoogleService-Info.plist"
APP_DIR="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
INFO="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
PB=/usr/libexec/PlistBuddy

if [ ! -f "$SRC" ]; then
  echo "warning: ios/Runner/GoogleService-Info.plist chưa có — app chạy offline, đăng nhập/phòng online chưa hoạt động. Xem docs/IOS_BUILD.md."
  exit 0
fi

cp "$SRC" "$APP_DIR/GoogleService-Info.plist"

REVERSED=$($PB -c "Print :REVERSED_CLIENT_ID" "$SRC" 2>/dev/null || true)
APP_ID=$($PB -c "Print :GOOGLE_APP_ID" "$SRC" 2>/dev/null || true)
ENCODED=""
[ -n "$APP_ID" ] && ENCODED="app-$(echo "$APP_ID" | tr ':' '-')"

$PB -c "Delete :CFBundleURLTypes" "$INFO" 2>/dev/null || true
$PB -c "Add :CFBundleURLTypes array" "$INFO"
$PB -c "Add :CFBundleURLTypes:0 dict" "$INFO"
$PB -c "Add :CFBundleURLTypes:0:CFBundleTypeRole string Editor" "$INFO"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$INFO"
i=0
for s in "$REVERSED" "$ENCODED"; do
  if [ -n "$s" ]; then
    $PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:$i string $s" "$INFO"
    i=$((i+1))
  fi
done
echo "Firebase config: đã chép GoogleService-Info.plist, URL schemes: $REVERSED $ENCODED"
