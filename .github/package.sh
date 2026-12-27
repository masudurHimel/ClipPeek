#!/bin/bash
# Zips ClipPeek.app and writes notes.md from the CHANGELOG section for the given version.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="$1"
ZIP="ClipPeek-$VERSION.zip"

ditto -c -k --keepParent ClipPeek.app "$ZIP"
CHANGES="$(awk -v heading="## [$VERSION]" '
    index($0, heading) == 1 { found = 1; next }
    found && /^## \[/ { exit }
    found { print }
' CHANGELOG.md)"
if [[ -z "$CHANGES" ]]; then
    echo "CHANGELOG.md has no section for $VERSION" >&2
    exit 1
fi
CHECKSUM="$(shasum -a 256 "$ZIP" | cut -d ' ' -f 1)"

cat > notes.md <<NOTES
$CHANGES

## Install

1. Download \`$ZIP\` and unzip it.
2. Move \`ClipPeek.app\` to \`/Applications\` and open it.
3. macOS will say it could not verify the app, because it is not notarized by Apple (that needs a paid developer account). Click **Done**, open **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

Prefer not to trust a download? Build it yourself: \`bash build.sh install\`.

SHA-256: \`$CHECKSUM\`
NOTES
