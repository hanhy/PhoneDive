<p align="center">
  <img src="docs/images/phonedive.svg" width="100%" alt="PhoneDive · 让视觉模型读屏、点按，并核对操作结果">
</p>

<div align="center">

**让 AI 在你的 iPhone 上打开应用、点按屏幕，再看一眼结果。**

[English](README_EN.md)　·　[真机实测](#真机实测)　·　[快速开始](#快速开始)　·　[百炼配置](#百炼配置)　·　[工作原理](#工作原理)

`iOS 26+`　 `SwiftUI + Rust`　 `CoreDevice`　 `开发者预览`

</div>

## 真机实测

**让模型算一道乘法很容易。让它逐个点对十个按键呢？**

我们把 iPhone 14 Pro 的系统计算器切到竖屏科学模式，先清零，再让 PhoneDive 打开计算器、输入算式并读回结果。模型拿到了每一步应该看到的表达式，没有拿到按钮坐标或答案。

| 屏幕上的输入 | 实际读数 | 手机操作 | 模型调用 | 总耗时 |
| :--- | :--- | :---: | :---: | ---: |
| `1,234 × 5,678` | **7,006,652** | 11 次 | 14 次 | **48.66 秒** |

<details>
<summary><b>展开复现条件、提示词和失败案例</b></summary>

测试使用 iOS 27.3、Xcode 27.3 和下方的百炼模型。11 次操作包括打开计算器和 10 次点按。我们重新打开计算器核对了原式和结果。封面为示意图。

> 只用系统计算器计算 1234 × 5678。通过 open_app 打开系统计算器，保持科学模式。已经清零，显示 0 就直接按 1。逐屏核对，忽略千位逗号。<br>
> 0 → 1 → 12 → 123 → 1234 → 1234× → 1234×5 → 1234×56 → 1234×567 → 1234×5678 → 等号。<br>
> 只有看到 1,234 才能按乘号。按等号后核对原式，报告实际结果。偏离、遇到弹窗或连续两次无变化就停止，不要操作其他应用。

此前模型曾提前按下乘号，输入了 `123 × 45,678`，也曾把数字 8 当成清除键。核对时要同时看**原式和答案**。上表记录一次有步骤提示的成功运行，不能推算平均速度或成功率。测试期间 USB 保持连接，尚未独立验证拔线运行。

</details>

## 快速开始

需要一台真实 iPhone、一台装有匹配版 Xcode 的 Mac、USB 数据线、Apple 开发签名和 Rust 工具链。首次安装先阅读 [iOS 安装指南](ios/docs/INSTALL.md)。

```sh
git clone https://github.com/hanhy/PhoneDive.git
cd PhoneDive/ios
rustup target add aarch64-apple-ios
scripts/build-idevice.sh
open iPhoneUse.xcodeproj
```

1. **签名安装**　启用 iPhone 开发者模式，在 Xcode 选择自己的开发团队，把 `ROUBAO_BUNDLE_ID` 改为唯一标识。内置 VPN 需要具备 Network Extension 权限的团队。免费签名方案见安装指南第 4 节。
2. **配对连接**　按指南第 5–6 节通过 USB 生成并导入本机配对文件。在 PhoneDive 设置里选择 VPN 方案，完成系统授权，确认显示「已连接此 iPhone」。
3. **配置模型**　在「模型配置」中填写自己的 Key，点「测试连接」。首次试运行建议只打开计算器，点一次数字并读回屏幕。

> [!TIP]
> 如果能打开 App，却在截图或点击时报 `ServiceNotFound`，先核对 Xcode 与设备系统版本，再检查开发者镜像。我们的测试机升级到 Xcode 27.3 并重新准备镜像后才出现所需服务。

## 百炼配置

| 设置项 | 测试使用的值 |
| --- | --- |
| 服务商 | 自定义接口 |
| 接口地址 | `https://dashscope.aliyuncs.com/compatible-mode/v1` |
| 模型 | `deepseek-v4.1-flash-1214` |
| API Key | 百炼北京地域的普通 API Key，按量计费 |

模型可用性取决于账号和地域。换用其他兼容接口时，先验证图片输入与工具调用。请在手机上填写密钥，避免将密钥写进源码。

> [!WARNING]
> **屏幕上可见的内容可能发往模型服务商**，包括通知、截图、识别文字和任务上下文。请先隐藏通知预览，只在自己的设备上监督运行。遇到密码、支付、账户授权或对外发送操作时请停止并亲自处理。不要公开配对文件、任务日志或签名材料。

## 工作原理

| 阶段 | 发生了什么 | 代码入口 |
| --- | --- | --- |
| 观察 | Swift 获取当前屏幕，提取文字和位置 | [PhoneAgent](ios/iPhoneUse/Agent/PhoneAgent.swift) |
| 决策 | 将画面和任务交给视觉模型，解析工具调用 | [ModelGateway](ios/iPhoneUse/Model/ModelGateway.swift) |
| 执行 | 通过本机隧道调用 CoreDevice，点按、滑动或输入 | [Rust 设备接口](ios/idevice-patch/probe.rs) |
| 核对 | 比较新旧画面，识别卡住的操作并让模型重新判断 | [PhoneStallMonitor](ios/iPhoneUse/Model/PhoneStallMonitor.swift) |

PhoneDive 在 [Roubao](https://github.com/Turbo1123/roubao) 的基础上适配了百炼模型。应用名称在手机本地匹配，提示词不再附带完整应用清单。外部任务链接先打开草稿。针对竖屏科学计算器，进度检测还会关注数字显示区，避免把按键没变误判成任务没动。

## 继续阅读

[使用指南](ios/docs/USAGE.md) · [架构设计](ios/docs/ARCHITECTURE.md) · [模型测试](ios/Tests/ModelGatewayTests) · [安全说明](ios/SECURITY.md) · [参与开发](ios/CONTRIBUTING.md)

本仓库保留了上游文档和历史演示，其中的「肉包 / Roubao」指上游项目。iOS 代码源自 [iphone-use-app](https://github.com/EliotAndres/iphone-use-app)，遵循 [AGPL-3.0](ios/LICENSE)。保留的 [Android 旧版](docs/ANDROID.md) 遵循 [MIT](LICENSE)。请按目录查看 [许可范围](LICENSING.md) 和 [第三方声明](ios/THIRD_PARTY_NOTICES.md)。
