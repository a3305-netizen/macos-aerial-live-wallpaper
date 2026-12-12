#!/bin/zsh -f
# Read-only test. No desktop window or login item is created.
set -eu
set -o pipefail
cd "${0:A:h:h}"
/bin/zsh -n Start.command
/bin/zsh -n Uninstall.command
./Start.command --plist | /usr/bin/plutil -lint -
digest=$(./Start.command --plist | /usr/bin/shasum -a 256 | /usr/bin/awk '{print $1}')
/usr/bin/grep -Fqx "expected='$digest'" Uninstall.command || {
    print -u2 "Review the player changes and update the uninstaller checksum to $digest"
    exit 1
}
./Start.command --plist | /usr/bin/plutil -extract ProgramArguments.4 raw -o - - |
    /usr/bin/cmp - <(./Start.command --source)
{ ./Start.command --source; /bin/cat tests/selection.js; } | /usr/bin/osascript -l JavaScript -
