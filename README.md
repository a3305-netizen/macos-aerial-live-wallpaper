# macOS Aerial Live Wallpaper

**Keep Apple’s aerial wallpaper moving after you unlock your Mac.** Pick a video in **System Settings → Wallpaper** and watch it loop behind your desktop icons. No extra app, menu bar icon, compiler or package manager.

**[Download for Mac ↓](https://github.com/a3305-netizen/macos-aerial-live-wallpaper/releases/latest/download/Aerial-Live-Wallpaper.zip)** &nbsp; · &nbsp; [简体中文](README.zh-CN.md) &nbsp; · &nbsp; [View the script](Start.command) &nbsp; · &nbsp; [Releases](https://github.com/a3305-netizen/macos-aerial-live-wallpaper/releases)

让苹果自带的航拍动态壁纸在解锁后继续播放。解压后双击 `Start.command`，无需安装第三方壁纸软件。**[中文使用说明 →](README.zh-CN.md)**

## Get started

1. Download the ZIP above and open the **Aerial Live Wallpaper** folder.
2. Double-click **`Start.command`**. When Terminal says “Desktop playback enabled”, you can close it. The player starts again at login.
3. Already using an Apple aerial? Show your desktop and look for motion. Otherwise, choose **one** aerial in System Settings → Wallpaper, enable **Show on all Spaces** if available and wait for its download to finish.

**First launch** · The scripts are unsigned. macOS may ask for confirmation or block a downloaded script. Review [Start.command](Start.command) and [Uninstall.command](Uninstall.command) before running them. If you trust the download, follow [Apple’s guidance for opening downloaded software](https://support.apple.com/en-us/102445). Keep system security protections enabled.

**Remove it** · Double-click **`Uninstall.command`** from the same ZIP. The player exits and its login item is removed. Your Apple wallpaper, screen saver and downloaded videos stay in place. To upgrade, run the old uninstaller before starting the new version.

## What moves on the desktop?

| Your wallpaper selection | Desktop behavior |
| --- | --- |
| Built-in default with one bundled movie, such as Golden Gate | Plays the local movie on a muted loop |
| A downloaded Landscape, Cityscape, Underwater or Earth aerial | Follows your selection, usually within five seconds of the download finishing |
| A still photo, a dynamic image that changes with the time of day, or an incomplete download | Leaves the normal macOS wallpaper visible |
| Shuffle or individual wallpaper overrides for Spaces or displays | Leaves control to macOS |

Verified on **Apple silicon with macOS 27.2.1**. Other releases are unverified. The script expects the per-user aerial video folder. macOS can change its undocumented wallpaper format and notifications.

## Why it works

[Apple’s aerial screen savers](https://support.apple.com/guide/mac-help/mchlp3013/mac) animate on lock and unlock. This script plays the local video in a separate, click-through window between the system wallpaper and Finder icons. Desktop playback has its own timeline, so an unlock or loop can jump to a different frame.

- **One installed file** — `~/Library/LaunchAgents/local.desktop.apple-aerial.plist`. It embeds the player and launches it with macOS’s `osascript` and JavaScript for Automation (JXA). You can move the download folder after starting.
- **One source of selection** — the script reads the chosen asset from `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`. It never writes to the wallpaper store. There is no second video library.
- **Local playback** — AppKit places a window on each screen. AVFoundation’s [AVPlayerLooper](https://developer.apple.com/documentation/avfoundation/avplayerlooper) repeats the video. The script pauses for lock, screen saver, display sleep and windows that macOS reports as fully covered. It uses energy while playing, including on battery.
- **Privacy** — no network requests by the scripts, no analytics, screenshots or Apple media in this repository. macOS handles video downloads. The scripts require no administrator account or changes to System Integrity Protection.

## If the desktop stays still

Select a single downloaded Apple aerial for all Spaces and displays. Check that login items are allowed, then double-click **Start.command** again. Repeating it does not start a second copy. If a configuration differs from this release, the scripts leave it alone.

For a read-only check, open Terminal in the extracted folder and run `./Start.command --check`. “Ready” means the selected file is playable. It does not test whether the window is visible.

<details>
<summary>Source and tests</summary>

The release ZIP contains the same two executable text files as this repository. On macOS, run the following from the repository directory.

```sh
./Start.command --source   # print the complete JXA player
./Start.command --plist    # print the LaunchAgent without installing it
./tests/test.zsh           # verify the packaging and wallpaper selection logic
```

The tests use in-memory settings. They do not install a login item or replace your desktop. The uninstaller verifies the exact generated plist checksum before removing it.

</details>

## Related projects

[Live Wallpaper](https://github.com/johnjyang/live-wallpaper) follows system selections using a Swift menu bar app. [AerialWall](https://github.com/LeifsterNYC/AerialWall) includes a video picker. [Tahoe Motion Wallpaper](https://github.com/victor-gurbani/tahoe-motion-wallpaper) uses JXA to change aerials on a schedule. This project focuses on continuous desktop playback using the tools already on your Mac.
