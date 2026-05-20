#!/bin/sh

# ----------------------------------
# Fill variables from Private/Archive.plist

PRIVATE_PLIST="$PROJECT_DIR/Private/Archive.plist"

if [ ! -f "$PRIVATE_PLIST" ]; then
    echo "Private/Archive.plist is missing, cannot archive." >&2
    exit 1
fi

get_private_setting ()
{
    defaults read "$PRIVATE_PLIST" "$1"
}

CERTIFICATE=$(      get_private_setting "certificate"      )
KEYCHAIN_PROFILE=$( get_private_setting "keychain-profile" )

# ----------------------------------

set_status ()
{
    THE_TIME=$(date +"%I:%M:%S %p")
    
    echo "# $FULL_PRODUCT_NAME"   > "${STATUS_MD}"
    echo                    >> "${STATUS_MD}"
    echo "\`$THE_TIME\`"    >> "${STATUS_MD}"
    echo "$1"               >> "${STATUS_MD}"
    
    if [[ -n "$2" ]]; then
        echo                    >> "${STATUS_MD}"
        echo "\`\`\`"           >> "${STATUS_MD}"
        echo "$2"               >> "${STATUS_MD}"
        echo "\`\`\`"           >> "${STATUS_MD}"
    fi
}

add_log ()
{
    echo $1 >> "${TMP_DIR}/log.txt"
}


# Prevent error log spam
unset XCODE_DEVELOPER_DIR_PATH

TMP_DIR=$(mktemp -d /tmp/"${PRODUCT_NAME}"-Archive.XXXXXX)
STATUS_MD="${TMP_DIR}/status.md"

printenv >> "${TMP_DIR}/env.txt"

# 1. Export archive to tmp location and set BUNDLE_FILE, push to parent directory
mkdir -p "${TMP_DIR}"

ARCHIVE_PLUGIN_FILE=$(find "${ARCHIVE_PATH}" -name "$FULL_PRODUCT_NAME" -type d | head -1)

RELEASE_DIR="${TMP_DIR}/Release"
mkdir "$RELEASE_DIR"

PLUGIN_FILE="$RELEASE_DIR/$FULL_PRODUCT_NAME"

cp -R "$ARCHIVE_PLUGIN_FILE" "$PLUGIN_FILE"

BUNDLE_FILE="$PLUGIN_FILE/Contents/Resources/SketchNoZip.bundle"

add_log "ARCHIVE_PATH = '$ARCHIVE_PATH'"
add_log "FULL_PRODUCT_NAME = '$FULL_PRODUCT_NAME'"
add_log "PLUGIN_FILE = '$PLUGIN_FILE'"
add_log "BUNDLE_FILE = '$BUNDLE_FILE'"

# Zip up $BUNDLE_FILE to $ZIP_FILE and upload to notarization server

ZIP_FILE="$TMP_DIR/${FULL_PRODUCT_NAME}.zip"
codesign --force --sign "$CERTIFICATE" "$BUNDLE_FILE"
ditto -c -k --keepParent "$BUNDLE_FILE" "$ZIP_FILE"
add_log "ZIP_FILE = '$ZIP_FILE'"

touch "$STATUS_MD"
set_status "Sending to Apple notary service. This may take several minutes."
open -b com.apple.dt.Xcode "$STATUS_MD"

xcrun notarytool submit "$ZIP_FILE" \
    --keychain-profile "$KEYCHAIN_PROFILE" \
    --output-format plist \
    --wait \
    1> "${TMP_DIR}/output-notarytool-submit.plist" \
    2> "${TMP_DIR}/output-notarytool-submit-err.txt"

if [ $? != 0 ]; then
    ERROR_LOG=$(fold -w 60 -s "${TMP_DIR}/output-notarytool-submit-err.txt")
    set_status "Error during submission." "$ERROR_LOG"
    exit
fi

SUBMIT_ID=$(    defaults read "${TMP_DIR}/output-notarytool-submit.plist" id)
SUBMIT_STATUS=$(defaults read "${TMP_DIR}/output-notarytool-submit.plist" status)
 
add_log "SUBMIT_ID = '$SUBMIT_ID'"
add_log "SUBMIT_STATUS = '$SUBMIT_STATUS'"

xcrun notarytool log "$SUBMIT_ID" \
    --keychain-profile "$KEYCHAIN_PROFILE" \
    1> "${TMP_DIR}/output-notarytool-log.txt" \
    2> "${TMP_DIR}/output-notarytool-log-err.txt"

if [[ "${SUBMIT_STATUS}" =~ "Accepted" ]] ; then
    set_status "Stapling file."
    xcrun stapler staple "$BUNDLE_FILE"

    set_status "Done!"

    pushd "$(dirname "$PLUGIN_FILE")" > /dev/null
    zip --symlinks -r "$RELEASE_DIR/SketchNoZip.zip" "$(basename "$PLUGIN_FILE")"
    popd > /dev/null
    
    open -a "Finder" "$RELEASE_DIR"

else 
    set_status "Received status of ${SUBMIT_STATUS}.\n\nFetching log."

    NOTARY_LOG=$(cat "${TMP_DIR}/output-notarytool-log.txt")
    
    set_status "Received status of ${SUBMIT_STATUS}." "$NOTARY_LOG"
fi
