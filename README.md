# SRTC Swift SDK

实时音视频通信 SDK，支持 iOS 16+ 与 macOS 12.3+。

> ⚠️ **1.15.0 起，视觉插件 `SRTCVisionKit`（虚拟背景 / 人像打码）与变声插件 `SRTCVoiceChanger` 需要能力授权码。**
> 已在用虚拟背景的接入方升级后若不设置授权码，功能照常工作，但画面右下角会带「SeaStart 未授权」水印；
> 变声未授权时会周期性叠加提示音。用 `from:` 声明依赖的工程会自动升到本版，请先联系我们获取授权码。
> 不使用这两个插件的工程不受影响。

本仓库只包含分发清单，SDK 以预编译 XCFramework 形式提供。

## 集成

在 `Package.swift` 中添加依赖：

```swift
dependencies: [
    .package(url: "https://github.com/seastart/srtc-swift-sdk.git", from: "1.18.0"),
]
```

在 target 中引用：

```swift
.product(name: "SRTC", package: "srtc-swift-sdk")
```

Xcode 图形界面：**File → Add Package Dependencies…**，填入本仓库地址。

WebRTC 依赖会自动解析，无需另行声明。

## 快速开始

```swift
import SRTC

let srtc = SRTCEngine()

// token 由你的业务后端签发，客户端不参与签名
let channel = try await srtc.joinChannel(token: token)
```

完整文档见 [docs.stmlink.com](https://docs.stmlink.com)。

## iOS 全屏屏幕共享（可选）

iOS 默认的屏幕共享是**应用内采集**，只能采到 App 自己的画面。要采整个系统屏幕，需要额外集成
一个 Broadcast Upload Extension，用本包的 `SRTCBroadcastKit` 产品：

1. Xcode **File → New → Target → Broadcast Upload Extension**，取消勾选 “Include UI Extension”。
2. 给扩展 target 加依赖 `SRTCBroadcastKit`，把模板生成的 `SampleHandler` 改成：

   ```swift
   import SRTCBroadcastKit

   class SampleHandler: SRTCBroadcastSampleHandler {}
   ```

3. App 与扩展加同一个 App Group（需在开发者后台注册），并在**扩展**的 Info.plist 写：

   ```xml
   <key>SRTCAppGroupIdentifier</key>
   <string>group.your.app.group</string>
   ```

4. 业务侧创建轨道时选全屏采集，并用 `SRTCBroadcastPicker` 让用户发起广播：

   ```swift
   let track = srtc.createLocalScreenTrack(
       preset: .h720p,
       mode: .broadcast(appGroup: "group.your.app.group")
   )
   try await track.startCapture()          // 只是开始监听，此时还没有画面
   try await channel.publishLocalTrack(track)
   ```

⚠️ 两条容易踩的：

- **`SRTCBroadcastKit` 只加到扩展 target**，不要同时加到 App target（App 侧的 `SRTC` 里已含
  同一份代码，一个进程里出现两份会让日志配置这类单例变成两个实例）。扩展 target 也**不要**
  依赖 `SRTC`——扩展进程内存上限 50MB，链上 WebRTC 很容易被系统杀掉。
- 全屏采集依赖真实签名与 App Group，**模拟器跑不通，必须真机**。扩展进程的日志不在 Xcode
  控制台，用 Console.app 按 subsystem `com.srtc.broadcast` 过滤。

## AI 降噪插件（可选）

`SRTCDeepFilterNet` 产品是基于 DeepFilterNet3 的 AI 降噪，与 Web 降噪插件同一份算法和模型。
给 App target 加依赖 `SRTCDeepFilterNet`，挂到引擎上即生效：

```swift
import SRTCDeepFilterNet

guard DeepFilterNetProcessor.isSupported else { return }   // 算力不足的设备隐藏开关
let denoiser = try DeepFilterNetProcessor(suppressionLevel: 50)
engine.audioCaptureProcessor = denoiser    // SDK 弱引用处理器，业务侧要自己持有 denoiser
engine.audioCaptureProcessor = nil         // 卸载
```

详细用法见文档站「AI 降噪」进阶实践页。

## 实时变声插件（可选）

`SRTCVoiceChanger` 产品是实时变声（音高与共振峰独立可调，隐藏说话人原声），与 Web 变声插件同一份算法，
不含降噪模型。给 App target 加依赖 `SRTCVoiceChanger`：

```swift
import SRTCVoiceChanger

let vc = VoiceChangerProcessor(.deep)      // 音高 -4 半音、共振峰 ×0.88
engine.audioCaptureProcessor = vc          // SDK 弱引用处理器，业务侧要自己持有 vc

// 与 AI 降噪串联：先降噪后变声（AudioProcessorChain 在 SRTC 本体里）
let chain = AudioProcessorChain([denoiser, vc])
engine.audioCaptureProcessor = chain       // 同样要自己持有 chain
```

保密优先：变声开启时内核出错、或当前采样率建不出变声实例，输出**静音**而不是原声；
只有 `vc.setEnabled(false)` 主动关闭时才直通原声。

能力授权：`VoiceChangerProcessor(.deep, license: "SKL1.…")`，SDK 自动用当前连接的服务器地址与 Bundle ID 校验，
`vc.licenseStatus` 查状态；未设置或无效时照常变声，但叠加提示音（第 2 秒起每 30 秒一声 1kHz）。

## 视觉插件（可选，虚拟背景 / 人像打码）

`SRTCVisionKit` 产品提供虚拟背景（人像分割 + 背景虚化 / 替换）与人像打码（马赛克 / 模糊），与 Web / Android / 鸿蒙同一份算法和模型，
日后美颜等视觉能力也放在这里。iOS 与 macOS 都可用。给 App target 加依赖 `SRTCVisionKit`：

```swift
import SRTCVisionKit

let vb = SRTCVirtualBackground.shared
try vb.install()                      // 加载内置模型，百毫秒级，别放主线程
engine.defaultVideoProcessors = [vb]  // 此后新建的摄像头轨道自动带上；未开启时零开销直通
vb.setBlur(level: 5)                  // 或 vb.setBackgroundImage(image)
try vb.setEnabled(true)
vb.setAnonymize()                     // 人像打码：马赛克 5 档、只打人像；与虚化 / 换背景互斥，后设置的生效
```

能力授权：`vb.setLicense("SKL1.…")`（虚化 / 换背景要含 `vb`，打码要含 `anon`），SDK 自动用当前连接的服务器地址与 Bundle ID 校验，
`vb.licenseStatus("vb")` 查状态；未设置或无效时照常工作，画面右下角带「SeaStart 未授权」水印。

1.10.x 及更早虚拟背景内置在 `SRTC` 里（`engine.installVirtualBackground()` 等），1.11.0 起拆成本插件，
迁移见文档站更新日志。

## 版本

当前版本 **1.18.0**（`SRTCBroadcastKit` **1.0.38**，与本包同 tag 发布，
两者始终配套，不需要也不应该单独指定版本）。

| 平台 | 最低版本 |
| --- | --- |
| iOS | 16.0 |
| macOS | 12.3 |
| Xcode | 15.0 |

虚拟背景（`SRTCVisionKit`）1.11.0 起 iOS / macOS 都可用（1.7.0 ~ 1.10.x 仅 iOS，1.4.0 ~ 1.6.x 的 macOS 下限是 14.0）。
