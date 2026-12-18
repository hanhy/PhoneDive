<p align="center">
  <img src="docs/images/phonedive.svg" width="100%" alt="PhoneDive · An iPhone agent that reads the screen, taps and verifies the result">
</p>

<div align="center">

**Give your iPhone a task. Watch it open an app, tap the screen and check the result.**

[简体中文](README.md)　·　[Device test](#device-test)　·　[Quick start](#quick-start)　·　[Model setup](#model-setup)　·　[How it works](#how-it-works)

`iOS 26+`　 `SwiftUI + Rust`　 `CoreDevice`　 `Developer preview`

</div>

## Device test

**A model can multiply two numbers. Can it hit the right ten keys?**

We cleared the scientific calculator on an iPhone 14 Pro in portrait mode. PhoneDive opened Calculator, entered the expression one key at a time and read the display. The model received intermediate expressions to check, without coordinates or the answer.

| Expression | Display | Device actions | Model calls | Elapsed |
| :--- | :--- | :---: | :---: | ---: |
| `1,234 × 5,678` | **7,006,652** | 11 | 14 | **48.66 s** |

<details>
<summary><b>Reproduce the run and inspect failure cases</b></summary>

We used iOS 27.3, Xcode 27.3 and the model listed below. The 11 actions include one app launch and ten taps. We reopened Calculator to verify the expression and result. The cover is an illustration.

> Open Calculator using open_app. Keep scientific mode. The display is already clear. When it reads 0, tap 1. Ignore thousands separators and check the display after every tap.<br>
> 0 → 1 → 12 → 123 → 1234 → 1234× → 1234×5 → 1234×56 → 1234×567 → 1234×5678 → equals.<br>
> Only multiply after seeing 1,234. Verify the full expression before reporting the displayed result. Stop on a mismatch, a dialog or two unchanged attempts. Stay in Calculator.

In earlier runs the model multiplied too early, entering `123 × 45,678`, or mistook 8 for Clear. Check **both the expression and the answer**. The table describes one guided success. It gives no estimate of typical latency or reliability. USB stayed connected throughout this test. Untethered execution remains unverified on this setup.

</details>

## Quick start

For initial setup, use a physical iPhone, a Mac with a matching Xcode release, a USB cable, an Apple signing team and Rust. Read the [iOS installation guide](ios/docs/INSTALL.en.md) before pairing.

```sh
git clone https://github.com/hanhy/PhoneDive.git
cd PhoneDive/ios
rustup target add aarch64-apple-ios
scripts/build-idevice.sh
open iPhoneUse.xcodeproj
```

1. **Sign and install.** Enable Developer Mode on the iPhone. Select your team and set a unique `ROUBAO_BUNDLE_ID` in Xcode. The built-in VPN requires Network Extension entitlements. See section 4 of the guide for the Personal Team alternative.
2. **Pair the device.** Follow sections 5–6 to generate and import the pairing file over USB. Choose your VPN mode in PhoneDive, review the system prompts and check the connection status.
3. **Test the model.** Enter your key in model settings and run the connection test. For a first task, open Calculator, tap a single digit and read it back.

> [!TIP]
> If an app opens but capture or touch returns `ServiceNotFound`, check your Xcode version and the mounted developer disk image. On the test device, the services appeared after updating Xcode to 27.3 and preparing the new image.

## Model setup

| Field | Tested configuration |
| --- | --- |
| Provider | Custom |
| Base URL | `https://dashscope.aliyuncs.com/compatible-mode/v1` |
| Model | `deepseek-v4.1-flash-1214` |
| API key | A standard pay-as-you-go Alibaba Cloud Model Studio key for Beijing |

Model access depends on your region and account. For other compatible endpoints, verify both image input and tool calls. Enter your key on the device.

> [!WARNING]
> **Your model provider can receive visible screen content**, including notification previews, screenshots, recognized text and task context. Hide notifications and supervise runs on your own device. Stop and take over for credentials, payments, account authorization and outgoing messages. Keep pairing files, logs and signing material private.

## How it works

| Stage | What happens | Source |
| --- | --- | --- |
| Observe | Capture the screen and extract text and positions | [PhoneAgent](ios/iPhoneUse/Agent/PhoneAgent.swift) |
| Decide | Send context to the vision model and parse its tool call | [ModelGateway](ios/iPhoneUse/Model/ModelGateway.swift) |
| Act | Tap, swipe or type through CoreDevice and the local tunnel | [Rust device interface](ios/idevice-patch/probe.rs) |
| Verify | Compare frames and flag repeated actions without progress | [PhoneStallMonitor](ios/iPhoneUse/Model/PhoneStallMonitor.swift) |

This [Roubao](https://github.com/Turbo1123/roubao) fork adds Model Studio support, resolves app names locally without attaching the installed app inventory to prompts, and opens external task links as drafts. In portrait scientific Calculator, progress detection checks the readout even when the keypad stays unchanged.

## Further reading

[Usage](ios/docs/USAGE.en.md) · [Architecture](ios/docs/ARCHITECTURE.md) · [Model tests](ios/Tests/ModelGatewayTests) · [Security](ios/SECURITY.md) · [Contributing](ios/CONTRIBUTING.md)

The inherited guides and demos refer to Roubao. The iOS code derives from [iphone-use-app](https://github.com/EliotAndres/iphone-use-app) under [AGPL-3.0](ios/LICENSE). The retained [legacy Android app](docs/ANDROID.md) uses [MIT](LICENSE). See [license scopes](LICENSING.md) and [third-party notices](ios/THIRD_PARTY_NOTICES.md).
