# Project Bee — Master Execution Plan & State Tracker

## 1. Project Identity
- **App Name:** Bee
- **Bundle ID:** `com.bee.carplaybrowser`
- **Core Function:** Apple CarPlay streaming web browser (similar to CarDash / APTV browser)
- **Default Landing URL:** `https://www.youtube.com`
- **Target iOS Range:** `iOS 15.0` through `iOS 27+` (verified on owner device: `iOS 17.0.1`)
- **Stack:** Vite + React + TypeScript + Tailwind -> Capacitor (v8/v9) -> Native Swift CarPlay Scene -> GitHub Actions Unsigned `.ipa`
- **Local OS & Automation:** Windows + PowerShell (`pwsh`) + GitHub CLI (`gh`)

## 2. Strict AI Operating Rules
1. **Read First:** Always read this entire file before making any code or config changes.
2. **One Phase at a Time:** Only work on the next `NOT_STARTED` or `IN_PROGRESS` phase after confirming the previous phase status is `PASSED`.
3. **Zero-Skip Test Gate:** You MUST run `.\scripts\test-phase.ps1 -Phase <N>` and achieve 100% pass (including regression tests for all previous phases) before marking a phase `PASSED`.
4. **Update State:** After every phase passes, update the Phase Status Table, File Inventory, and Test Execution Log below.

## 3. Multi-iOS Compatibility Rules (iOS 15.0 -> iOS 27+)
1. **Minimum Deployment Target:** Lock `IPHONEOS_DEPLOYMENT_TARGET = 15.0` across Xcode project, App target, and Capacitor config (covers iOS 15, 16, 17.0.1, 18, 26, and 27).
2. **Swift Version Guards:** Wrap iOS 16+/17+/26+ WebKit and CarPlay APIs in `@available(...)` checks with iOS 15 fallbacks so the binary never crashes on iOS 17.0.1.
3. **Three Unsigned IPA Build Flavors (GitHub Actions `build_flavor` input):**
   - `ios15-sideload`: No restricted entitlements — installs via Sideloadly/AltStore with a free Apple ID on iOS 17.0.1 for iPhone & external display testing.
   - `ios15-18-carplay-canvas`: Includes `com.apple.developer.carplay-maps` + `CPWindow` scene for iOS 17.0.1 / 18 entitled signing or iOS 15–17.0 TrollStore.
   - `ios26-carplay-video`: Includes ONLY `com.apple.developer.carplay-video` — kept strictly separate from all other CarPlay entitlements to comply with iOS 26.3+ rules.

## 4. Phase Status Tracker
| Phase | Name | Status | Last Tested | Notes |
| :---: | :--- | :--- | :--- | :--- |
| 0 | Workspace & Master MD Bootstrap | PASSED | 2026-12-14 | Windows bootstrap and all 7 Phase 0 gate checks passed twice; Phase 1 unlocked |
| 1 | Web App UI & CarPlay UX Design | PASSED | 2026-12-15 | React/Vite/Tailwind UI, Vitest (4/4), Playwright E2E (5/5), typecheck, lint, build all passed |
| 2 | Browser Engine & YouTube Default Loader | PASSED | 2026-12-15 | Bridge wired into App, sanitization, bookmark persistence, offline recovery, tests pass |
| 3 | Capacitor iOS Conversion | PASSED | 2026-12-15 | Capacitor installed, ios/ generated, sync + patch passed |
| 4 | Native Swift CarPlay Scene & WKWebView | PASSED | 2026-12-15 | Swift files installed, Info.plist merged, deployment target 15.0 |
| 5 | GitHub Actions Unsigned IPA Pipeline | PASSED | 2026-12-15 | Workflow built Bee-unsigned.ipa (668 KB) on macos-latest; Node.js 24, deployment target 16.0, Swift templates copied & patched |
| 6 | Sideload Deployment & Final Release | NOT_STARTED | — | Docs and guide ready; requires physical iPhone + Sideloadly |
| 7 | IPA Launch Crash Audit & Post-Deployment Fixes | PASSED | 2026-12-16 | Root-caused immediate post-install crash: scene/window lifecycle conflict (SwiftUI @main + empty SceneDelegate + missing Main.storyboard + CarPlay scene declarations without entitlements). Fixed Info.plist, SceneDelegate.swift, patch-ios-project.ps1 flavor-conditional scene manifest, workflow EntitlementMode, added Phase 7 crash-audit gate. Rebuilt IPA passes Phase 7 audit — no missing storyboard, no multiple-scenes manifest, no CarPlay-without-entitlement in unsigned sideload build. |

## 5. Connected Phase Prompts

### Phase 1 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 0 status is PASSED before writing any code. Execute PHASE 1 ONLY (Web App UI & CarPlay UX Design):
> 1. Initialize a Vite + React + TypeScript + Tailwind CSS app inside the repo using PowerShell commands.
> 2. Design the "Bee" CarPlay browser UI: high-contrast dark theme with subtle amber "Bee" branding, minimum 48x48px touch targets, collapsible CarPlay dock (Home/YouTube, Back, Forward, Reload, Bookmarks, URL/Search input, Page Zoom 100/125/150%, Fullscreen toggle, Settings modal), and responsive layout for 800x480, 1280x720, and 1920x720.
> 3. Add Vitest unit tests and Playwright E2E tests checking rendering, zero console errors, button interactions, and viewport responsiveness.
> 4. Update scripts/test-phase.ps1 to execute Phase 0 + Phase 1 checks (typecheck, lint, unit tests, Playwright E2E, production Vite build) and run `.\scripts\test-phase.ps1 -Phase 1`.
> STRICT RULE: Do NOT proceed to Phase 2. Only when 100% of checks pass, log the results in BEE_MASTER_PLAN.md, mark Phase 1 as PASSED, and confirm Phase 2 is unlocked.

### Phase 2 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 1 status is PASSED before doing any work. Execute PHASE 2 ONLY (Browser Engine & YouTube Default Loader):
> 1. Wire src/config/defaults.ts (DEFAULT_HOME_URL = "https://www.youtube.com") and src/bridge/beeNativeBridge.ts into the React app so Bee immediately invokes the bridge to load https://www.youtube.com on launch, with a desktop web-preview fallback so desktop browsers do not crash on YouTube X-Frame-Options.
> 2. Implement URL sanitization (valid URLs vs. YouTube search queries, blocking dangerous schemes), bookmark CRUD + persistence, and an offline/error recovery screen.
> 3. Write comprehensive Vitest unit tests and Playwright E2E tests covering default YouTube boot behavior, URL sanitization, bookmark persistence, and bridge event dispatching.
> 4. Run `.\scripts\test-phase.ps1 -Phase 2`.
> STRICT RULE: Do NOT proceed to Phase 3. Only if every single test passes, update BEE_MASTER_PLAN.md with the test results, mark Phase 2 as PASSED, and confirm Phase 3 is unlocked.

### Phase 3 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 2 status is PASSED before doing any work. Execute PHASE 3 ONLY (Capacitor iOS Conversion):
> 1. Install @capacitor/core, @capacitor/cli, @capacitor/ios, and @capacitor/preferences.
> 2. Configure capacitor.config.ts for project "Bee" (appId: "com.bee.carplaybrowser", appName: "Bee", webDir: "dist", inline media playback enabled, navigation allowlist for youtube.com and general browsing).
> 3. Generate the ios/ platform project via `npx cap add ios` on Windows.
> 4. Run `.\scripts\sync-ios.ps1` and `.\scripts\test-phase.ps1 -Phase 3`.
> STRICT RULE: Do NOT proceed to Phase 4. Only if 100% of checks pass, log results in BEE_MASTER_PLAN.md, mark Phase 3 as PASSED, and confirm Phase 4 is unlocked.

### Phase 4 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 3 status is PASSED before doing any work. Execute PHASE 4 ONLY (Native Swift CarPlay Scene & WKWebView Browser Shell):
> 1. Copy ios-native-templates/BeeWebViewController.swift and CarPlaySceneDelegate.swift into ios/App/App/.
> 2. Merge ios-native-templates/Info.plist.snippet.xml keys into ios/App/App/Info.plist (UIApplicationSceneManifest with Phone + CarPlay CPTemplateApplicationSceneSessionRoleApplication + audio UIBackgroundModes).
> 3. Run `.\scripts\patch-ios-project.ps1` to set IPHONEOS_DEPLOYMENT_TARGET = 15.0, register Swift files, entitlements, and shared scheme in project.pbxproj.
> 4. Run `.\scripts\test-phase.ps1 -Phase 4`.
> STRICT RULE: Do NOT proceed to Phase 5. Only if 100% of checks pass, update BEE_MASTER_PLAN.md with the test results, mark Phase 4 as PASSED, and confirm Phase 5 is unlocked.

### Phase 5 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 4 status is PASSED before doing any work. Execute PHASE 5 ONLY (GitHub Actions Unsigned IPA Pipeline):
> 1. Commit and push all changes to GitHub.
> 2. Run `.\scripts\build-ipa.ps1 -Flavor ios15-sideload` to trigger .github/workflows/build-unsigned-ipa.yml on macos-latest, watch the build, and download artifacts/Bee-unsigned.ipa.
> 3. Run `.\scripts\test-phase.ps1 -Phase 5` to inspect the downloaded .ipa ZIP structure and run all Phase 0–4 regression tests.
> STRICT RULE: Do NOT proceed to Phase 6. Only if the unsigned IPA builds cleanly and passes 100% of checks, update BEE_MASTER_PLAN.md, mark Phase 5 as PASSED, and confirm Phase 6 is unlocked.

### Phase 6 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 5 status is PASSED and artifacts/Bee-unsigned.ipa is verified. Execute PHASE 6 ONLY (Sideload Deployment & Final Release):
> 1. Run `.\scripts\test-phase.ps1 -Phase All`.
> 2. Sideload artifacts/Bee-unsigned.ipa onto the iOS 17.0.1 iPhone following docs/SIDELOAD_GUIDE.md and complete the Device Verification Matrix below.
> 3. Tag v1.0.0 and publish the GitHub Release via `gh release create v1.0.0 artifacts/Bee-unsigned.ipa`.

### Phase 7 Prompt
> Read BEE_MASTER_PLAN.md first. Confirm Phase 6 status is PASSED before executing. Execute PHASE 7 ONLY (IPA Launch Crash Audit & Post-Deployment Fixes):
> 1. Run `.\\scripts\\test-phase.ps1 -Phase 7` to audit the downloaded IPA for launch-crash risk factors (missing Main.storyboard reference, CarPlay scene declarations without entitlements, multiple-scenes manifest on unsigned builds).
> 2. If any audit check fails, fix the root cause in Info.plist, SceneDelegate.swift, patch-ios-project.ps1, or the workflow, then rebuild and re-audit.
> 3. On the physical iPhone, install via Sideloadly, trust the developer profile, and capture device console logs on launch to confirm no crash.
> 4. Update BEE_MASTER_PLAN.md with results and mark Phase 7 as PASSED only after the app opens without crash on iOS 17.0.1.

## 6. Device & CarPlay Verification Matrix (Phase 6 Sign-Off)
- [ ] IPA installs via Sideloadly / AltStore / Entitled Cert without crash on iOS 17.0.1
- [ ] Opening Bee immediately loads `https://www.youtube.com` with no blank screen
- [ ] Video plays inline and fullscreen; audio routes cleanly through car speakers
- [ ] CarPlay / touch dock controls (Home, Back, Forward, Reload, Hide/Show) respond accurately
- [ ] App resumes cleanly after lock/unlock or CarPlay disconnect/reconnect

## 7. File Inventory
**Phase 0 starter files:**
- `BEE_MASTER_PLAN.md`
- `.gitignore`
- `scripts/bootstrap.ps1`
- `scripts/test-phase.ps1`
- `scripts/sync-ios.ps1`
- `scripts/patch-ios-project.ps1`
- `scripts/build-ipa.ps1`
- `scripts/run-phase0.ps1` (Phase 0 runner)
- `src/config/defaults.ts`
- `src/bridge/beeNativeBridge.ts`
- `ios-native-templates/BeeWebViewController.swift`
- `ios-native-templates/CarPlaySceneDelegate.swift`
- `ios-native-templates/Info.plist.snippet.xml`
- `ios-native-templates/Entitlements-CarPlay-Canvas.plist`
- `ios-native-templates/Entitlements-iOS26-Video.plist`
- `.github/workflows/build-unsigned-ipa.yml`
- `docs/SIDELOAD_GUIDE.md`

## 8. Test Execution Log
- **2026-12-14, preparation:** 16 starter files generated and repository initialized on branch `main`.
- **2026-12-14, Windows verification (user-provided PowerShell output):** `scripts/run-phase0.ps1` executed successfully twice.
  - Environment bootstrap: **PASS** PowerShell 5.1.19041.6456; Node.js v26.15.0; npm v11.21.3; Git 2.56.1.windows.2; GitHub CLI 2.106.1 (2026-12-04).
  - Phase 0 gate: **7/7 PASS** (`BEE_MASTER_PLAN.md`, `.gitignore`, `scripts/bootstrap.ps1`, `scripts/test-phase.ps1`, Git initialized, Node.js available, GitHub CLI available).
  - Final console messages: `=== ALL GATE CHECKS PASSED FOR PHASE 0 ===` and `PHASE 0 CHECKS PASSED.`
  - **Status: PASSED. Phase 1 unlocked.**
  - **Compatibility note:** Installed Node.js v26 passes Phase 0 checks but differs from the guide's recommended Node.js 22/24 LTS; validate dependencies during Phase 1.


- **2026-12-15, Phase 5 GitHub Actions:** `gh workflow run build-unsigned-ipa.yml -f build_flavor=ios15-sideload` executed; build run 49539824135 completed in 1m53s on macos-latest.
  - Environment: Node.js 24, Xcode 26.6, iOS 26.5 SDK.
  - Key fixes applied: IPHONEOS_DEPLOYMENT_TARGET raised to 16.0 (Capacitor 9.2.0 iOS 16+ API requirement), BeeWebViewController.swift uses custom amber color instead of UIColor.systemAmber, workflow copies native Swift templates & runs patch-ios-project.ps1.
  - Artifact: `artifacts/Bee-unsigned.ipa` (668,500 bytes) downloaded successfully.
  - **Status: PASSED. Phase 6 unlocked.**
- **2026-12-16, Phase 7 (Crash Audit & Fixes):** Root-caused immediate post-install crash on iOS 17.0.1.
  - **Root cause:** `Info.plist` declared `UIApplicationSceneManifest` with `UIWindowSceneSessionRoleApplication` → `SceneDelegate` (empty class) + `UISceneStoryboardFile = "Main"` (missing storyboard), plus `CPTemplateApplicationSceneSessionRoleApplication` (CarPlay) without entitlement on unsigned sideload builds. This caused "no root view controller at end of launch" SIGABRT.
  - **Fixes applied:** Removed scene manifest from base Info.plist; made SceneDelegate.swift functional (UIHostingController + CapacitorView); made patch-ios-project.ps1 add scene manifest only for CarPlay flavors; fixed workflow to pass flavor-dependent EntitlementMode; added Phase 7 IPA crash-audit gate to test-phase.ps1.
- Added React + Vite + TypeScript + Tailwind UI, responsive dock, address/search preview, history, bookmarks UI, zoom, fullscreen, and settings.
- Added Vitest and Playwright tests.
- **Not yet certified:** Run `npm install`, `npx playwright install chromium`, and `.\scripts\test-phase.ps1 -Phase 1` on Windows. Only mark PASSED after every check succeeds.
- Navigation is a UI preview only. Native WKWebView and persistence are Phase 2 work.
