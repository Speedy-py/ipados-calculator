# Calculator for iPadOS 17 / iOS 17

A native SwiftUI calculator replicating Apple's modern Calculator app, designed for iPhone and iPad (including iPad 6th generation), with a Standard keypad, a full Scientific calculator, order-of-operations expression evaluation, and persistent calculation history.

No external dependencies, no network access, no analytics, no private APIs.

## Requirements

- macOS with **Xcode 15.0+** (Xcode 15.3+ recommended)
- iOS / iPadOS **17.0+** deployment target
- Physical **arm64** device for the IPA (iPhone or iPad)
- Simulator supported for running the unit tests

## Build an unsigned IPA for KSign

1. Open `CalculatorApp/CalculatorApp.xcodeproj` in Xcode on macOS.
2. Select the **CalculatorApp** scheme and any **iOS Device** destination (or run the script below).
3. From the project root, run:

```bash
chmod +x scripts/build-ipa.sh
./scripts/build-ipa.sh
```

This produces **`build/CalculatorApp-unsigned.ipa`** containing `Payload/CalculatorApp.app`, built for `arm64` only, with `MinimumOSVersion = 17.0` and no code signature.

### Change the bundle identifier

The default bundle identifier is `com.ipadoscalculator.app`. To use your own unique identifier (recommended for KSign):

```bash
BUNDLE_ID=com.yourname.calculator ./scripts/build-ipa.sh
```

You can also change `PRODUCT_BUNDLE_IDENTIFIER` in Xcode under **CalculatorApp → Build Settings → Product Bundle Identifier**.

### Sign with KSign

1. Transfer `build/CalculatorApp-unsigned.ipa` to your Mac or Windows PC.
2. In KSign, import the IPA and sign it with your Apple Developer signing certificate + matching provisioning profile (or your sideloading certificate).
3. Install the signed IPA on iPadOS 17+.

### Automated builds with GitHub Actions

`.github/workflows/build.yml` runs on a macOS GitHub-hosted runner with Xcode:

- Triggers on pushes to `main` and on manual **Run workflow** (`workflow_dispatch`).
- Manual runs accept a `bundle_id` input (default `com.ipadoscalculator.app`).
- Runs `scripts/build-ipa.sh` (arm64-only, iOS 17.0, code signing disabled, no Apple Developer credentials).
- Verifies the IPA exists, is a valid zip, contains only `arm64`, has `MinimumOSVersion = 17.0`, and has no `_CodeSignature` before uploading it as the `CalculatorApp-unsigned-IPA` artifact.

Download the artifact and sign it with KSign.

### Run unit tests

```bash
./scripts/build-ipa.sh test
```

Or in Xcode: select the **CalculatorApp** scheme, choose an iOS 17+ Simulator, and press **⌘U**.

## Project layout

```
CalculatorApp/
  CalculatorApp.xcodeproj/          Xcode project + shared scheme
  CalculatorApp/
    CalculatorApp.swift             @main app entry point
    ContentView.swift               state, settings persistence
    Engine/
      CalculatorTypes.swift         angle mode, operators, scientific keys, history model
      MathFunctions.swift           trig, hyperbolic, roots, logs, factorial, domains
      ScientificEvaluator.swift     tokenizer + recursive-descent parser with precedence
      CalculatorFormatter.swift     display grouping, precision, expression typography
      CalculatorEngine.swift        standard + scientific state machine
    Managers/
      HistoryManager.swift          atomic JSON persistence in Application Support
      Haptics.swift                 hardware-gated light impact feedback
    Views/
      CalculatorTheme.swift         Apple palette + low-cost press animation
      CalculatorButton.swift        circular button, SF Symbols, haptics
      DisplayView.swift             right-aligned expression + auto-sizing result
      StandardKeypad.swift          4 x 5 reference layout
      ScientificKeypad.swift        6 x 5 panel (iPad/landscape) + scroll strip (portrait)
      CalculatorView.swift          responsive GeometryReader layout
      HistoryView.swift             grouped history, reuse, swipe-delete, clear
    Assets.xcassets/                AppIcon (1024x1024) + AccentColor
    Info.plist                      device families, orientations, dark style, min OS
  CalculatorAppTests/               XCTest suites (engine, evaluator, formatter, history)
scripts/
  build-ipa.sh                      unsigned arm64 IPA build script
  generate_project.py               regenerates project.pbxproj if files are added
  generate_icon.py                  regenerates the 1024x1024 app icon
```

## Calculation behavior

- Standard 4×5 keypad matching the reference: `⌫ AC % ÷`, `7 8 9 ×`, `4 5 6 −`, `1 2 3 +`, `+/− 0 . =`
- Full expression line above the result (e.g. `38,670÷50,000` → `0.7734`)
- Standard arithmetic with mathematical order of operations, chained calculations, operator switching, highlighted active operator, `C`/`AC` state, repeated `=`, decimal precision, automatic font scaling, and division-by-zero error handling
- Apple-style contextual percentages (`200+10% = 220`, `200−10% = 180`, `200×10% = 20`)
- Scientific functions: `sin`, `cos`, `tan`, `sin⁻¹`, `cos⁻¹`, `tan⁻¹`, `sinh`, `cosh`, `tanh`, `log`, `ln`, `log₂`, `xʸ`, `x²`, `x³`, `√x`, `∛x`, `x!`, `π`, `e`, `1/x`, `|x|`, `EXP`, parentheses, `DEG/RAD`, and memory (`MC`, `MR`, `M+`, `M−`)
- History sheet on iPhone, popover on iPad; tap an entry to reuse its result; swipe to delete or clear all; saved locally and persisted across launches

## Performance notes for older iPads (iPad 6th gen / A10)

- Pure SwiftUI + Foundation + UIKit + CoreHaptics; no third-party frameworks
- Haptic generator is only allocated when `CHHapticEngine.capabilitiesForHardware().supportsHaptics` is true (iPad 6th gen has no Taptic Engine)
- Simple 80 ms scale press animation; no continuous animations, blur, or heavy compositing
- History capped at 250 JSON entries and written atomically on a utility background queue
- ARM64-only release build with whole-module Swift optimization

## Build environment note

The project was authored on Windows, where Xcode, the Swift compiler, and iOS SDKs are unavailable. The sources, Xcode project, assets, and build script are complete; compiling the IPA requires macOS with Xcode — either locally with the instructions above or automatically via `.github/workflows/build.yml` on GitHub Actions.
