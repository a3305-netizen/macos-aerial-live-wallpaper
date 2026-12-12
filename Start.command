#!/bin/zsh -f
# macOS Aerial Live Wallpaper. Double-click to start for the current user.
set -eu
set -o pipefail
umask 077
label='local.desktop.apple-aerial'
domain="gui/$EUID"
target="$domain/$label"
agents="$HOME/Library/LaunchAgents"
file="$agents/$label.plist"

# The only runtime dependency is macOS. This function prints the entire player.
player_source() {
    /bin/cat <<'JXA'
// Desktop playback of the selected Apple aerial. Only reads local Apple assets.
// macOS invokes this script with /usr/bin/osascript -l JavaScript via launchd.
ObjC.import('AppKit')
ObjC.import('AVFoundation')
ObjC.import('CoreGraphics')
ObjC.import('CoreMedia')
ObjC.import('QuartzCore')
var app, poll
var home = ObjC.unwrap($.NSHomeDirectory())
var root = home + '/Library/Application Support/com.apple.wallpaper/'
var store = root + 'Store/Index.plist'
var defaultFolder = '/System/Library/Wallpapers/.default/'
var fm = $.NSFileManager.defaultManager
// Leave a gap between the wallpaper window and Finder's desktop icons.
var desktopLevel = $.CGWindowLevelForKey($.kCGDesktopWindowLevelKey) + 1
var nc = $.NSNotificationCenter.defaultCenter
var ws = $.NSWorkspace.sharedWorkspace.notificationCenter
var dn = $.NSDistributedNotificationCenter.defaultCenter
var observers = [], screens = [], current = '', reading = false
var sleeping = false, inactive = false, saver = false, locked = false

function observe(center, name, action) {
    observers.push(center.addObserverForNameObjectQueueUsingBlock(name, $(), $.NSOperationQueue.mainQueue, action))
}

function readSession() {
    var session = ObjC.castRefToObject($.CGSessionCopyCurrentDictionary())
    if (session.isNil()) return
    locked = !!ObjC.unwrap(session.objectForKey('CGSSessionScreenIsLocked'))
    inactive = ObjC.unwrap(session.objectForKey('kCGSSessionOnConsoleKey')) === false
}
// A default selection has no assetID. Avoid guessing when several movies exist.
function bundledMovie() {
    var names = ObjC.deepUnwrap(fm.contentsOfDirectoryAtPathError(defaultFolder, Ref())) || []
    var movies = names.filter(function(name) { return /\.mov$/i.test(name) })
    return movies.length === 1 ? defaultFolder + movies[0] : ''
}

function selectedVideo(dict) {
    if (dict.isNil()) return ''
    // Leave custom Spaces, per-display setups, shuffles and photos to macOS.
    if (Number(dict.objectForKey('Displays').count) || Number(dict.objectForKey('Spaces').count)) return ''
    var all = dict.objectForKey('AllSpacesAndDisplays')
    if (all.isNil()) return ''
    var which = ObjC.unwrap(all.objectForKey('Type')) === 'linked' ? 'Linked' : 'Desktop'
    var content = all.valueForKeyPath(which + '.Content')
    if (content.isNil()) return ''
    var shuffle = content.objectForKey('Shuffle')
    if (!shuffle.isNil() && ObjC.unwrap(shuffle) !== '$null') return ''
    var choices = content.objectForKey('Choices')
    if (Number(choices.count) !== 1) return ''
    var choice = choices.firstObject
    var provider = ObjC.unwrap(choice.objectForKey('Provider')) || ''
    if (provider === 'default') return bundledMovie()
    if (!/^com\.apple\.wallpaper\.(choice|extension)\.aerials?$/.test(provider)) return ''
    var data = choice.objectForKey('Configuration')
    if (data.isNil() || !Number(data.length)) return ''
    var config = $.NSPropertyListSerialization.propertyListWithDataOptionsFormatError(data, 0, Ref(), Ref())
    if (config.isNil() || !config.isKindOfClass($.NSDictionary)) return ''
    var id = ObjC.unwrap(config.objectForKey('assetID'))
    if (typeof id !== 'string' || !/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(id)) return ''
    return root + 'aerials/videos/' + id.toUpperCase() + '.mov'
}

function currentVideo() {
    try {
        return selectedVideo($.NSDictionary.dictionaryWithContentsOfFile(store))
    } catch (e) {
        // Fall back to the system wallpaper if the private store format changes.
        return ''
    }
}

function openMovie(path) {
    if (!path || !fm.isReadableFileAtPath(path)) return null
    var url = $.NSURL.fileURLWithPath(path)
    var asset = $.NSClassFromString('AVURLAsset').URLAssetWithURLOptions(url, {})
    if (asset.isPlayable && $.CMTimeGetSeconds(asset.duration) > 0 &&
        Number(asset.tracksWithMediaType('vide').count) > 0) return asset
    return null
}

function makeScreen(screen, asset) {
    var item = $.NSClassFromString('AVPlayerItem').playerItemWithAsset(asset)
    var player = $.NSClassFromString('AVQueuePlayer').alloc.init
    player.muted = true
    player.preventsDisplaySleepDuringVideoPlayback = false
    var looper = $.NSClassFromString('AVPlayerLooper').playerLooperWithPlayerTemplateItem(player, item)
    // Borderless windows never request keyboard focus.
    var w = $.NSWindow.alloc.initWithContentRectStyleMaskBackingDefer(
        screen.frame, $.NSWindowStyleMaskBorderless, $.NSBackingStoreBuffered, false)
    w.releasedWhenClosed = false
    w.opaque = false
    w.backgroundColor = $.NSColor.clearColor
    w.hasShadow = false
    w.ignoresMouseEvents = true
    w.level = desktopLevel
    w.collectionBehavior = $.NSWindowCollectionBehaviorCanJoinAllSpaces |
        $.NSWindowCollectionBehaviorStationary | $.NSWindowCollectionBehaviorIgnoresCycle |
        $.NSWindowCollectionBehaviorFullScreenNone
    w.excludedFromWindowsMenu = true
    w.canHide = false
    w.hidesOnDeactivate = false
    var layer = $.NSClassFromString('AVPlayerLayer').playerLayerWithPlayer(player)
    layer.videoGravity = 'AVLayerVideoGravityResizeAspectFill'
    layer.frame = w.contentView.bounds
    w.contentView.layer = layer
    w.contentView.wantsLayer = true
    return {window:w, layer:layer, player:player, looper:looper, shown:false, playing:false}
}

function sync() {
    if (reading) return
    // Hide during lock and sleep. Keep covered windows ordered so AppKit can
    // report when the desktop becomes visible again.
    var show = !(sleeping || inactive || locked || saver)
    screens.forEach(function(s) {
        if (show !== s.shown) {
            s.shown = show
            if (show) s.window.orderFrontRegardless
            else s.window.orderOut($())
        }
        var play = show && (s.window.occlusionState & $.NSWindowOcclusionStateVisible) !== 0
        if (play !== s.playing || (play && Number(s.player.rate) === 0)) {
            s.playing = play
            if (play) s.player.play
            else s.player.pause
        }
    })
}

function clear() {
    var old = screens
    screens = []
    current = ''
    old.forEach(function(s) {
        s.player.pause
        s.looper.disableLooping
        s.window.orderOut($())
        s.layer.player = $()
        s.player.removeAllItems
        s.window.close
    })
}

function update(force) {
    if (reading) return
    reading = true
    try {
        var path = currentVideo()
        if (path && !fm.isReadableFileAtPath(path)) path = ''
        if (force || path !== current || screens.some(function(s){return Number(s.player.status) === 2 || Number(s.looper.status) === 2})) {
            clear()
            if (path) {
                var asset = openMovie(path)
                if (asset) {
                    var list = $.NSScreen.screens
                    for (var i=0; i<list.count; i++) screens.push(makeScreen(list.objectAtIndex(i),asset))
                    if (screens.length) current = path
                }
            }
        }
    } catch (e) {
        clear()
    } finally {
        reading = false
    }
    sync()
}

function begin() {
    readSession()
    observe(ws, $.NSWorkspaceScreensDidSleepNotification, function(){sleeping=true; sync()})
    observe(ws, $.NSWorkspaceScreensDidWakeNotification, function(){sleeping=false; readSession(); update(false)})
    observe(ws, $.NSWorkspaceSessionDidResignActiveNotification, function(){inactive=true; sync()})
    observe(ws, $.NSWorkspaceSessionDidBecomeActiveNotification, function(){readSession(); update(false)})
    observe(dn, 'com.apple.screenIsLocked', function(){locked=true; sync()})
    observe(dn, 'com.apple.screenIsUnlocked', function(){locked=false; saver=false; update(false)})
    observe(dn, 'com.apple.screensaver.didstart', function(){saver=true; sync()})
    observe(dn, 'com.apple.screensaver.didstop', function(){saver=false; sync()})
    observe(nc, $.NSApplicationDidChangeScreenParametersNotification, function(){update(true)})
    observe(nc, $.NSWindowDidChangeOcclusionStateNotification, function(){sync()})
    observe(ws, $.NSWorkspaceActiveSpaceDidChangeNotification, function(){update(false)})
    update(true)
}

function run(argv) {
    if (argv.length === 1 && argv[0] === 'check') {
        var path = currentVideo()
        if (!path) return 'Native wallpaper. Select one Apple aerial for all Spaces and displays.'
        if (!openMovie(path)) return 'No playable local video yet. Check the download in System Settings.'
        return 'Ready: ' + path.split('/').pop()
    }
    if (argv.length) throw Error('Expected no arguments or check')
    app = $.NSApplication.sharedApplication
    app.setActivationPolicy(2) // NSApplicationActivationPolicyProhibited
    begin()
    poll = $.NSTimer.scheduledTimerWithTimeIntervalRepeatsBlock(5, true, function() { update(false) })
    poll.tolerance = 1
    app.run
}
JXA
}

make_agent() {
    /bin/cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$label</string>
    <key>LimitLoadToSessionType</key><string>Aqua</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/osascript</string>
        <string>-l</string><string>JavaScript</string>
        <string>-e</string>
        <string><![CDATA[$(player_source)]]></string>
    </array>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
    <key>ThrottleInterval</key><integer>60</integer>
</dict>
</plist>
PLIST
}

check_video() {
    player_source | /usr/bin/osascript -l JavaScript - check
}

is_loaded() {
    /bin/launchctl print "$target" >/dev/null 2>&1
}

fail() {
    print -u2 -r -- "$1"
    exit 1
}

case "${1:-start}" in
    --check) check_video; exit ;;
    --source) player_source; exit ;;
    --plist) make_agent; exit ;;
    start) ;;
    *) fail 'Usage: Start.command [--check | --source | --plist]' ;;
esac

(( EUID != 0 )) || fail 'Run as the logged-in user. 请用当前用户运行，无需 sudo。'
/bin/mkdir -p "$agents"
tmp=$(/usr/bin/mktemp "$agents/.aerial.XXXXXXXX")
trap '/bin/rm "$tmp"' EXIT
make_agent > "$tmp"
/usr/bin/plutil -lint -s "$tmp"
/bin/chmod 600 "$tmp"

# Refuse unrelated jobs and modified files. A second click is safe.
if [[ -L "$file" || -e "$file" ]]; then
    if [[ -L "$file" || ! -f "$file" ]] || ! /usr/bin/cmp -s "$tmp" "$file"; then
        fail 'A different configuration exists. Nothing changed. 已有其他版本或自定义配置，请先检查原文件。'
    fi
elif is_loaded; then
    fail 'Another service has this name. 同名服务正在运行，未作更改。'
else
    /bin/ln "$tmp" "$file"
fi

if ! is_loaded; then
    if ! /bin/launchctl bootstrap "$domain" "$file"; then
        fail 'Could not start. Check Login Items & Extensions or run Uninstall.command. 启动失败，请检查登录项与扩展。'
    fi
fi
/bin/sleep 1
if ! /bin/launchctl print "$target" | /usr/bin/grep '^[[:space:]]*pid = [0-9]' >/dev/null; then
    fail 'No running process. Check Login Items & Extensions. 未检测到进程，请检查登录项与扩展。'
fi
print 'Desktop playback enabled. You can close Terminal.'
print '桌面航拍已启用，下次登录时自动启动。可以关闭终端。'
result=$(check_video)
print -r -- "$result"
if [[ "$result" != Ready:* ]]; then
    print 'Choose one downloaded aerial in System Settings → Wallpaper. Enable Show on all Spaces.'
    print '请在「系统设置 → 墙纸」选择单个已下载的航拍视频，开启「在所有空间中显示」。'
fi
