#!/bin/zsh -f
# Remove only the LaunchAgent shipped with this release.
set -eu
set -o pipefail
label='local.desktop.apple-aerial'
target="gui/$EUID/$label"
file="$HOME/Library/LaunchAgents/$label.plist"
expected='f20dfa9954a9a6305379a15105ffa6d89a896ad6dcf0069dd8c67b429dec46ee'

if (( EUID == 0 )); then
    print -u2 'Run as the logged-in user. 请用当前用户运行，无需 sudo。'
    exit 1
fi
if [[ ! -e "$file" && ! -L "$file" ]]; then
    print 'No installation found. 未找到启动项。'
    exit 0
fi
if [[ -L "$file" || ! -f "$file" ]] || [[ "$(/usr/bin/shasum -a 256 "$file" | /usr/bin/awk '{print $1}')" != "$expected" ]]; then
    print -u2 'Different version or custom settings. Use the matching uninstaller.'
    print -u2 '版本不同或文件已修改，未删除。请使用对应版本的卸载脚本。'
    exit 1
fi
if /bin/launchctl print "$target" >/dev/null 2>&1; then
    /bin/launchctl bootout "$target"
fi
/bin/rm "$file"
print 'Removed the player and login item. Your Apple wallpaper settings are unchanged.'
print '已移除桌面播放器和启动项，保留苹果原有的墙纸与屏保设置。'
