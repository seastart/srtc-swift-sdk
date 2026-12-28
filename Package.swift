// swift-tools-version: 5.9
//
// SRTC Swift SDK —— 二进制分发清单
//
// 本文件由构建脚本自动生成，请勿手工编辑版本号与 checksum。

import PackageDescription

let package = Package(
    name: "srtc-swift-sdk",
    platforms: [
        // macOS 12.3 是屏幕共享用的 ScreenCaptureKit 起点；虚拟背景（视觉插件）iOS / macOS 都可用。
        // 见源码仓 Package.swift 顶部的说明。
        // 1.3.x 及更早是 iOS 13 / macOS 10.15；1.4.0 ~ 1.6.x 是 iOS 16 / macOS 14
        .iOS(.v16),
        .macOS("12.3"),
    ],
    products: [
        .library(
            name: "SRTC",
            targets: ["SRTCSDK"]
        ),
        // iOS 屏幕共享（全屏采集）的扩展侧库。
        //
        // ⚠️ 只加到 Broadcast Upload Extension 的 target 上，**不要**加到 App target：
        // App 侧的 SRTC 里已经静态含有同一份代码，一个进程里出现两份同名类型会让
        // 日志配置这类单例变成两个实例，dyld 还可能报 class implemented in both。
        // 扩展进程有 50MB 内存上限，所以它也绝不能反过来去链 SRTC。
        .library(
            name: "SRTCBroadcastKit",
            targets: ["SRTCBroadcastKit"]
        ),
        // AI 降噪插件（可选）。单独成产品：内核与模型约 11MB，不用降噪的接入方不必付这份体积。
        // 挂到 App target，`import SRTCDeepFilterNet`。
        .library(
            name: "SRTCDeepFilterNet",
            targets: ["SRTCDeepFilterNetSDK"]
        ),
        // 实时变声插件（可选），隐藏说话人原声；不含降噪模型。挂到 App target，`import SRTCVoiceChanger`。
        // 与降噪串联用 SDK 本体的 AudioProcessorChain（先降噪后变声）
        .library(
            name: "SRTCVoiceChanger",
            targets: ["SRTCVoiceChangerSDK"]
        ),
        // 视觉插件（可选）：虚拟背景，日后美颜等视觉能力也放这里。单独成产品：推理运行时静态链入约 29MB，
        // 不用的接入方不必付这份体积。挂到 App target，`import SRTCVisionKit`
        .library(
            name: "SRTCVisionKit",
            targets: ["SRTCVisionKitSDK"]
        ),
    ],
    dependencies: [
        // WebRTC。公开 API 已不暴露任何底层 WebRTC 类型，但 SRTC 在运行时动态链接
        // LiveKitWebRTC.framework，所以依赖仍需声明。由下面的中转 target 自动传递给
        // 接入方 —— 接入方不必在自己的 Package.swift 里重复写这一条。
        .package(url: "https://github.com/livekit/webrtc-xcframework.git", exact: "144.7559.10"),
    ],
    targets: [
        // 预编译的 SDK 本体。`import SRTC` 导入的就是它。
        .binaryTarget(
            name: "SRTC",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-sdk-1.23.0.zip",
            checksum: "c005a93ef97fad30e60a20ffe4e9ea6f5f5ec22e0fc0f72383a709eee21a93f0"
        ),
        // 中转 target。binaryTarget 自己不能声明 dependencies，所以套一层普通 target
        // 把 WebRTC 依赖传递给使用方 —— 否则每个接入方都得自己再写一遍 WebRTC 依赖。
        .target(
            name: "SRTCSDK",
            dependencies: [
                "SRTC",
                .product(name: "LiveKitWebRTC", package: "webrtc-xcframework"),
            ],
            path: "Sources/SRTCSDK"
        ),
        // 屏幕共享扩展侧。不依赖 WebRTC，所以直接暴露 binaryTarget，不需要中转 target。
        // 与 SRTC 同 tag 发布，两侧线传协议因此始终匹配。
        .binaryTarget(
            name: "SRTCBroadcastKit",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-broadcastkit-1.0.44.zip",
            checksum: "599a99310dc637d7392ffd9fa7017a39b0d6a21e2781db38aa24faa2f87502dc"
        ),
        // AI 降噪插件本体，动态链接 SRTC.framework（不含 SRTC 的代码）。与 SRTC 同 tag 发布。
        .binaryTarget(
            name: "SRTCDeepFilterNet",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-deepfilternet-1.23.0.zip",
            checksum: "1fe18735202ca8597fbec67c3017d753682f262bf7b805e6048be46768804d7a"
        ),
        // 中转 target：把 SRTC（及 WebRTC）一并传递给只声明了降噪产品的接入方
        .target(
            name: "SRTCDeepFilterNetSDK",
            dependencies: ["SRTCDeepFilterNet", "SRTCSDK"],
            path: "Sources/SRTCDeepFilterNetSDK"
        ),
        // 变声插件本体，动态链接 SRTC.framework（不含 SRTC 的代码），变声内核已静态链入。与 SRTC 同 tag 发布。
        .binaryTarget(
            name: "SRTCVoiceChanger",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-voicechanger-1.23.0.zip",
            checksum: "243c2586a630d67b9d5a99c4862c92a8f33976050846c77bec293ec53ade5a48"
        ),
        // 中转 target：把 SRTC（及 WebRTC）一并传递给只声明了变声产品的接入方
        .target(
            name: "SRTCVoiceChangerSDK",
            dependencies: ["SRTCVoiceChanger", "SRTCSDK"],
            path: "Sources/SRTCVoiceChangerSDK"
        ),
        // 视觉插件本体，动态链接 SRTC.framework（不含 SRTC 的代码）。与 SRTC 同 tag 发布。
        .binaryTarget(
            name: "SRTCVisionKit",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-visionkit-1.23.0.zip",
            checksum: "17b0acbc0ac8f4ff99619721add7c7e908347e56a4d5b0ffc7138af5a663eeb8"
        ),
        // 中转 target：把 SRTC（及 WebRTC）一并传递给只声明了视觉插件产品的接入方
        .target(
            name: "SRTCVisionKitSDK",
            dependencies: ["SRTCVisionKit", "SRTCSDK"],
            path: "Sources/SRTCVisionKitSDK"
        ),
    ]
)
