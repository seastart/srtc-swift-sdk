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
        // AI 降噪插件（DeepFilterNet3，可选）。单独成产品：内核与模型约 13MB，不用降噪的接入方不必付这份体积。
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
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-sdk-1.20.0.zip",
            checksum: "a871f19d24e514c87c382d930fc276b11e283c25a2f3ac1b359cbe53bedc8eba"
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
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-broadcastkit-1.0.41.zip",
            checksum: "cbc42d40f14ad8b79556ebae0867355590b0c7f9bd9474566a2312d06b9e674c"
        ),
        // AI 降噪插件本体，动态链接 SRTC.framework（不含 SRTC 的代码）。与 SRTC 同 tag 发布。
        .binaryTarget(
            name: "SRTCDeepFilterNet",
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-deepfilternet-1.20.0.zip",
            checksum: "a18302a0847c14770c2bbdf938d6ef3f1f73e2aeb67823f468dbc85fc1d989c6"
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
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-voicechanger-1.20.0.zip",
            checksum: "99df3896abf25c24653b53e3c431c5bb47aa7601672a60646385157181a1041f"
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
            url: "https://repo.open.seastart.cn/repository/vcs-releases/rtc-swift-visionkit-1.20.0.zip",
            checksum: "46bfb2cfeec932c63c476405c7cc52a9aa1c364e63e7eaf784bff2fe9c73a855"
        ),
        // 中转 target：把 SRTC（及 WebRTC）一并传递给只声明了视觉插件产品的接入方
        .target(
            name: "SRTCVisionKitSDK",
            dependencies: ["SRTCVisionKit", "SRTCSDK"],
            path: "Sources/SRTCVisionKitSDK"
        ),
    ]
)
