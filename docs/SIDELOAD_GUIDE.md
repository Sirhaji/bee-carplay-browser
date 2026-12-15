# Project Bee — Sideloading & CarPlay Guide (iOS 15.0 – iOS 27+)

## 1. Choosing the Right Unsigned IPA Flavor
| Device iOS Version | Signing Method | Workflow Flavor | CarPlay Behavior |
| :--- | :--- | :--- | :--- |
| **iOS 17.0.1 (Your iPhone)** with Free Apple ID | Sideloadly / AltStore / SideStore | `ios15-sideload` | Runs `https://www.youtube.com` full-screen on iPhone (Apple strips CarPlay entitlements on free profiles). |
| **iOS 17.0.1 – 18.x** with Entitled Dev/Enterprise Cert | Sideloadly / Xcode / ESign | `ios15-18-carplay-canvas` | Appears on CarPlay dashboard and renders Bee's `WKWebView` directly in `CPWindow`. |
| **iOS 15.0 – 17.0** | TrollStore (CoreTrust) | `ios15-18-carplay-canvas` | Permanently signed without 7-day expiry; CarPlay entitlements remain intact. |
| **iOS 26.0 – 27.x** | Apple Developer (`carplay-video`) | `ios26-carplay-video` | Official parked-only CarPlay video entitlement (`com.apple.developer.carplay-video`). |

## 2. Installing on Windows via Sideloadly (iOS 17.0.1)
1. Download **Sideloadly** for Windows and connect your iPhone via USB (trust the computer on your iPhone).
2. Drag `artifacts\Bee-unsigned.ipa` into Sideloadly.
3. Enter your Apple ID and click **Start** (free Apple IDs re-sign every 7 days; Sideloadly can auto-refresh over Wi-Fi).
4. On your iPhone, open **Settings -> General -> VPN & Device Management**, tap your Apple ID profile, and tap **Trust**.
5. Launch **Bee** — it opens `https://www.youtube.com` immediately.
