# iOS 适配验证记录

日期：2026-12-08。基线为上游 v1.9.4，提交 c7ea485。本地平台为 Windows 11。

| 检查 | 结果 | 范围 |
| --- | --- | --- |
| npm ci --ignore-scripts | 通过 | 安装 package-lock 锁定依赖；另添加 pako 类型定义 |
| prepare:ios | 通过 | 已连续执行两次，补丁可重复执行 |
| TypeScript 默认配置 | 通过 | tsc --noEmit |
| TypeScript iOS 模块解析 | 通过 | tsc --project tsconfig.ios.json --noEmit |
| ESLint | 通过 | 本分支修改/新增的 TS、TSX、配置和测试脚本 |
| 兼容性回归测试 | 12/12 通过 | Node 测试、转译后的 iOS JS 适配层及模拟原生接口 |
| iOS Metro Release bundle | 通过 | 生成 main.jsbundle，复制 8 个资源 |
| 配置静态检查 | 通过 | workflow YAML、plist、storyboard XML、打包 shell 语法 |
| Xcode 原生设备编译 | 通过 | GitHub macOS 15 Intel / Xcode 16.4，运行 48018918491：ARCHIVE SUCCEEDED |
| CommonCrypto/Security 原生加密测试 | 通过 | GitHub macOS runner 上运行 crypto-smoke.m，验证 AES/RSA 格式 |
| unsigned IPA 打包 | 通过 | 运行 48018918491 已上传 IPA；Windows 下载后的 ZIP、设备平台、架构、资源和 framework 依赖检查通过 |
| Windows 重签名及安装 | 未运行 | 由用户在本机提供自己的 Apple ID 或证书 |
| iPhone 16 Pro Max 真机验证 | 未运行 | 启动、音源、播放、锁屏、控制中心、音频打断、连续切歌 |

本地验证使用应用附带的 Node 24.22.3，云端配置 Node 22。Windows 上无法验证 Apple SDK、CocoaPods 依赖集成、JavaScriptCore 原生行为、音频会话或实际签名安装结果。

回归测试覆盖：

- iOS 与 Android 共用的音源协议预加载脚本保持一致。
- 音源初始化、能力过滤、歌曲 URL 请求、非法 URL 拒绝。
- HTTP 请求回调、取消请求、定时器及取消定时器。
- 运行时 token 校验、隔离环境中无 React Native 桥接、禁用动态 Function。
- md5/AES 协议数据格式（通过 Node crypto 模拟原生调用验证）。
- gzip 字符串、二进制文件与标准 gzip 的互通。
- iOS 缓存清理范围、文件选择取消、系统语言映射。
- 播放器元数据调用参数与 Android 分支的差异。

这些检查没有调用真实在线音源，没有进行真实网络歌曲播放。Node vm 的隔离测试不能代替 JavaScriptCore 原生测试。Windows 签名安装和真机测试仍是后续验收的必要步骤。

## 音源可用性的验收条件

当前适配提供自定义 `.js` 音源的运行接口，应用不附带可用音源。已通过的协议回归测试使用模拟请求和测试 URL；原生加密测试也不访问音乐服务。这些结果不代表某个第三方音源目前能取得真实歌曲地址。

验收实际音源时，需要记录脚本版本、测试日期和网络条件，并分别确认：

1. 从 iOS 文件选择器导入成功，音源初始化成功，显示其支持的平台和音质。
2. 对该音源声明支持的歌曲和音质，请求返回可访问的音频地址。仅能搜索歌曲或显示歌单不算通过播放验证。
3. iPhone 上实际播放出声，暂停、拖动进度和切歌正常。
4. 锁屏后继续播放，验证控制中心与耳机控制，并跨歌曲连续播放至少 10 分钟。

目前尚未获得用户实际使用的音源脚本，也没有上述在线音源或真机验证结果。

## 已生成的设备包

- 成功构建：[运行 48018918491](https://github.com/xiahoudunkeng/lx-music-ios/actions/runs/48018918491)。
- 构建源码提交：`52ed62408c1354729666c766e7c25d04c0967954`。
- 文件：`LX-Music-unsigned.ipa`，9,711,549 字节（约 9.7 MB）。
- 版本：1.9.4（81），bundle identifier：`cn.toside.music.mobile.ios`。
- 平台：iPhoneOS / arm64，最低 iOS 15.1，SDK：iphoneos18.5。
- SHA-256：`ace410c408c9c45fbc0f4aa9d2d033a7f3a90539d98dbbfe5dc737ecf09b35b0`。
- Windows 检查：ZIP CRC、未加密的 Mach-O 设备可执行文件、后台音频声明、main.jsbundle、音源 preload、字体与 Hermes framework 均符合预期。
- 未包含 provisioning profile；该文件须在用户本机重新签名后安装。

此记录仅证明构建产物通过上述检查，不代表已完成 iPhone 启动或在线歌曲播放验证。
