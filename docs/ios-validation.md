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
| Xcode 原生设备编译 | 未运行 | 等待用户仓库上的 GitHub macOS runner |
| CommonCrypto/Security 原生加密测试 | 未运行 | 已编写 crypto-smoke.m，由 macOS workflow 执行 |
| unsigned IPA 打包 | 未运行 | 需要先完成原生编译 |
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

这些检查没有调用真实在线音源，没有进行真实网络歌曲播放。Node vm 的隔离测试不能代替 JavaScriptCore 原生测试。首次云端构建和真机测试仍是后续验收的必要步骤。
