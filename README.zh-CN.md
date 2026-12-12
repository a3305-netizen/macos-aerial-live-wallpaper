# macOS 航拍动态壁纸

**解锁 Mac 后，让苹果自带的航拍视频在桌面继续播放。** 在「系统设置 → 墙纸」里选好视频，桌面图标下方就能看到海浪、云层和城市景观在动。无需安装第三方壁纸软件，也不用编译。

**[下载 Mac 一键使用包 ↓](https://github.com/a3305-netizen/macos-aerial-live-wallpaper/releases/latest/download/Aerial-Live-Wallpaper.zip)** &nbsp; · &nbsp; [English](README.md) &nbsp; · &nbsp; [查看脚本](Start.command) &nbsp; · &nbsp; [历史版本](https://github.com/a3305-netizen/macos-aerial-live-wallpaper/releases)

## 如何使用

1. 下载上面的 ZIP，解压并打开 **Aerial Live Wallpaper** 文件夹。
2. 双击 **`Start.command`**。看到「桌面航拍已启用」后就可以关闭终端。下次登录时会自动启动。
3. 已经使用苹果航拍墙纸的用户，直接回到桌面即可。否则，请在「系统设置 → 墙纸」里选择**单个航拍视频**。如果有「在所有空间中显示」选项，请打开它，等待视频下载完成。

**首次打开**　脚本未经签名。macOS 可能要求确认或阻止打开。请先检查[启用脚本](Start.command)和[卸载脚本](Uninstall.command)，确认下载来源可信后，参考[苹果官方说明](https://support.apple.com/zh-cn/102445)处理安全提示。无需关闭系统安全保护。

**恢复原状**　双击同一个压缩包里的 **`Uninstall.command`**。播放器和登录启动项会一起移除，保留原墙纸、锁屏、屏幕保护程序和下载的视频。升级前请用旧版的卸载脚本移除旧版。

## 哪些壁纸会持续播放？

| 在系统里选择的墙纸 | 桌面效果 |
| --- | --- |
| 只带一段视频的系统默认墙纸，例如金门大桥 | 静音循环播放自带视频 |
| 已下载的风景、城市景观、水下环境、地球航拍 | 自动跟随，通常在视频下载完成后约 5 秒生效 |
| 静态图片、随时间变化明暗的动态墙纸、未下载完成的视频 | 保持系统原有效果 |
| 随机播放航拍、为不同桌面空间或显示器分别设置墙纸 | 交由 macOS 管理 |

在 **Apple 芯片、macOS 27.2.1** 上验证过。其他系统版本尚未验证。脚本依赖当前用户的航拍视频目录，系统更新可能改变配置格式或通知机制。

## 工作原理

[苹果的航拍墙纸](https://support.apple.com/zh-cn/guide/mac-help/mchlp3013/27/mac/27)在锁定和解锁时会播放动画。脚本在系统墙纸和访达图标之间创建一个不接收鼠标点击的窗口，循环播放同一段本地视频。桌面和锁屏的播放进度各自独立，解锁或循环时可能出现画面跳转。

- **只安装一份用户配置**　`~/Library/LaunchAgents/local.desktop.apple-aerial.plist` 内嵌播放器脚本。登录时由系统自带的 `osascript` 运行 JavaScript for Automation（JXA）。启用后可以移动下载文件夹。
- **跟随系统选择**　只读 `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`，不修改原墙纸设置，也不复制视频。
- **播放与耗电**　通过 AppKit 和 AVFoundation 的 [AVPlayerLooper](https://developer.apple.com/documentation/avfoundation/avplayerlooper) 循环播放。锁屏、进入屏保、显示器休眠或系统报告播放窗口被完全遮挡时暂停。使用电池时仍会播放，会增加耗电。
- **隐私**　脚本不联网、不截图、不收集使用数据，不需要管理员权限。视频由 macOS 下载，仓库不包含苹果视频素材。

## 桌面没有动怎么办？

确认选择了一个已经下载的航拍视频，所有空间和显示器使用同一张墙纸。检查「登录项与扩展」是否允许运行，再双击 **Start.command**。重复启动不会多开播放器。遇到其他版本或手动改过的同名配置，脚本会保留原文件。

需要进一步排查时，可在解压目录打开终端，运行 `./Start.command --check`。显示 `Ready` 说明本地视频可播放，窗口是否可见仍要看桌面。

<details>
<summary>查看源码与测试方法</summary>

发布包中的两个脚本与仓库中的同名文件一致。开发者可在仓库目录运行以下命令。

```sh
./Start.command --source   # 输出完整 JXA 播放器源码
./Start.command --plist    # 查看将生成的启动项配置
./tests/test.zsh           # 校验打包内容、卸载校验值和墙纸选择逻辑
```

测试使用内存中的模拟配置，不会安装启动项或修改桌面。卸载脚本会先核对配置文件的校验值。

</details>

## 相关项目

[Live Wallpaper](https://github.com/johnjyang/live-wallpaper) 通过 Swift 菜单栏应用跟随系统墙纸。[AerialWall](https://github.com/LeifsterNYC/AerialWall) 提供独立的视频选择器。[Tahoe Motion Wallpaper](https://github.com/victor-gurbani/tahoe-motion-wallpaper) 用系统脚本按时段切换墙纸。这里的脚本版专注于免装应用，让系统选中的航拍在桌面持续播放。
