#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

readonly usage="usage: ASC_KEY_ID=<key ID> ASC_ISSUER_ID=<issuer ID> ios-release.sh [commit], with the key in ~/.appstoreconnect/private_keys/AuthKey_<key ID>.p8"
[ $# -le 1 ] || { echo "$usage" >&2; exit 2; }
: "${ASC_KEY_ID:?$usage}" "${ASC_ISSUER_ID:?$usage}"
readonly api_key=$HOME/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8
[ -f "$api_key" ] || { echo "no App Store Connect API key at $api_key" >&2; exit 1; }
source "$(dirname "${BASH_SOURCE[0]}")/ios-build.sh"

if [ -n "$(git -C "$repo" status --porcelain)" ]; then
	echo "commit or stash your changes first" >&2
	exit 1
fi
authentication=(-allowProvisioningUpdates -authenticationKeyPath "$api_key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
readonly authentication
lock_root "$ios_release_root"
archive "$ios_release_root" "${authentication[@]}"
hermetic xcodebuild -exportArchive -archivePath "$ios_release_root/Espivalka.xcarchive" -exportOptionsPlist "$ios_release_root/src/ios/ExportOptions.plist" \
	-exportPath "$ios_release_root/export" "${authentication[@]}" > "$ios_release_root/export.log" 2>&1 ||
	{ echo "the upload failed, see $ios_release_root/export.log" >&2; exit 1; }

info() { plutil -extract "$1" raw -o - "$(archived_app "$ios_release_root")/Info.plist"; }
echo "uploaded Espivalka $(info CFBundleShortVersionString) ($(info CFBundleVersion)) of $commit to App Store Connect"
