# Windows + iPhone 的 iOS 适配版

这是基于上游 v1.9.4（c7ea485）制作的个人 iOS 移植分支，分支名为 `codex/ios-port`。它不是原作者发布的 iOS 成品。

## 当前状态

已实现 iOS 侧的音源脚本执行桥接、加密、文件导入、文件读写、侧栏、安全区域和播放器接口适配，并添加 macOS 云端构建。

Windows 与 GitHub macOS 上已完成的检查见 [验证记录](ios-validation.md)。[云端构建 48018918491](https://github.com/xiahoudunkeng/lx-music-ios/actions/runs/48018918491) 已成功完成 Xcode 设备归档、IPA 打包和上传。产物为 iPhoneOS / arm64 未签名 IPA，版本 1.9.4（81），最低 iOS 15.1，约 9.7 MB。

IPA 已下载并通过 ZIP 完整性、Mach-O 设备平台与架构、资源及 Hermes framework 依赖检查。它尚未签名安装，也未在 iPhone 真机测试；真实在线音源、实际播放、锁屏与控制中心行为仍待验证。

## 不用 Mac 的构建流程

1. 用你自己的 GitHub 账号 Fork 上游项目，进入 Fork 的 Actions 页面启用工作流。
2. 把这个工作区的 `codex/ios-port` 分支推送到你的 Fork。请只添加自己的仓库作为新 remote，不要推送到原作者仓库：

   ```powershell
   cd C:\Users\hyd\.codex\worktrees\lx-ios\lx-music-mobile
   git remote add ios-fork https://github.com/你的用户名/你的仓库名.git
   git push -u ios-fork codex/ios-port
   ```

3. 推送该分支会自动触发 `iOS unsigned IPA`。构建使用 GitHub 的 macOS runner，无需自己的 Mac。首次原生构建可能暴露依赖或编译问题，需要根据日志继续修复。
4. 成功后，在该次运行的 Artifacts 中下载 `LX-Music-iOS-unsigned`，解压得到 `LX-Music-unsigned.ipa`。若失败，下载 `iOS-build-diagnostics` 并查看失败步骤。
5. 该 IPA 是 iPhone arm64 设备包，必须先在本地重新签名才能安装。它不包含 Apple ID、签名证书、描述文件或开发者团队信息。

如果将工作流合并到 Fork 的默认分支，也可以在 Actions 中点 Run workflow，手动填写 bundle identifier。保持同一个 bundle identifier 和签名方式，方便后续覆盖安装并保留应用数据。

如果从源码 ZIP 开始，请将完整源码放到你自己的仓库，包含隐藏的 `.github` 目录。不要只上传 ios 文件夹。推送到 `codex/ios-port` 分支可触发自动构建；默认分支上的工作流可以手动运行。

## 在 Windows 上签名安装

### Apple ID 自签

用你已有的 Windows 自签工具打开下载的 IPA，连接 iPhone，按工具流程在本机登录 Apple ID 并安装。以 Sideloadly 为例，Apple ID 在它的本地界面填写。Apple ID 免费签名有有效期和安装数量限制，按工具显示的状态续签。

iPhone 上如出现提示，按系统要求信任开发者和启用开发者模式。具体入口与 iOS 版本和签名方式有关。

### 证书签名

在你使用的签名工具中选择 IPA、匹配的证书及私钥（通常是 p12）和有效的 provisioning profile。描述文件需要允许目标 bundle identifier 和目标设备；签名工具还需要重新签名应用内的 frameworks。安装是否成功取决于证书、描述文件、设备授权和工具处理结果，仍需实际验证。

所有 Apple ID 密码、证书及私钥都保留在你的电脑。GitHub 工作流不需要配置签名 Secrets。

## 首次安装后测试

- 打开应用，确认能完成启动及协议确认，显示正常中文和图标。
- 在“设置 → 基本设置 → 自定义源管理”通过 iOS“文件”导入你自己的 js 音源，并确认初始化成功。
- 搜索歌曲，播放、暂停、切换歌曲、拖动进度；验证当前使用音源的请求与加密兼容性。
- 播放后锁屏，测试连续播放、控制中心/锁屏控制和耳机控制，跨歌曲连续播放至少 10 分钟。
- 测试来电或其他音频打断后的行为，以及切换网络后的恢复。
- 测试侧栏、播放详情、横竖屏、灵动岛和底部手势区；需要真机确认没有遮挡。
- 如需歌单同步，允许系统的本地网络访问，并测试与电脑的同步。

应用沿用上游的自定义音源机制；不附送音源或可用歌曲 URL。真实音源和真机播放尚未验证，具体验收条件见 [音源验证说明](ios-validation.md#音源可用性的验收条件)。格式支持也受 iOS 原生播放器约束，例如 FLAC/OGG 及特殊流媒体需按实际文件验证。

## 当前范围与限制

- 桌面悬浮歌词没有实现；保留应用内歌词。相关设置在 iOS 隐藏。
- 上游 ExoPlayer 的持久播放缓存和 audio offload 属于 Android 功能；iOS 暂不提供这些选项。普通网络缓冲由 iOS 播放器管理。
- 文件选择使用 iOS 文件选择器并将选中文件复制到应用沙盒；目录浏览局限于应用 Documents。它不拥有 Android 式的全盘目录权限。
- 本地音频读取基础元数据和旁边的 lrc 文件；暂不支持写入音频标签/封面、读取内嵌封面或内嵌歌词。
- 上游 APK 自动升级在 iOS 禁用。更新需要重新构建、签名和安装 IPA。
- 退出按钮在 iOS 隐藏；定时停止可停止音频，应用关闭由系统管理。

## 本地开发与验证

Node 22 为构建环境；不要使用 Windows 当前默认的旧 Node 16。安装锁定依赖时跳过 Git 依赖的 prepare 脚本：这些锁定包已包含其发布后的 JS 文件，重新执行 prepare 会额外安装它们的开发依赖。

```shell
npm ci --ignore-scripts
npm run prepare:ios
npm run typecheck
npm run typecheck:ios
npm run test:ios
npm run bundle:ios
```

`prepare:ios` 会为固定版本的 TrackPlayer iOS 源码补上两个遗漏的 Promise resolve，脚本可重复运行。不要手工修改 node_modules；重装后重新运行此脚本。

真正的设备编译需 macOS/Xcode。云端使用 macOS 15 Intel runner、Xcode 16.4、Ruby 3.3、CocoaPods 1.16.2。`scripts/ios/crypto-smoke.m` 在 macOS 上验证 CommonCrypto/Security 的 AES/RSA 格式后再执行设备编译。构建结果必须包含 main.jsbundle、音源预加载脚本和字体，并验证产物为 iPhoneOS/arm64 后才打包。
