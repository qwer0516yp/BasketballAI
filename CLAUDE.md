# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**BasketballAI** — an iOS SwiftUI app (modeled after HomeCourt) that uses Apple Vision body-pose detection to track basketball shots in real time, measure biomechanics, and visualize court heatmaps.

## Building

This is a source-only project — there is no Xcode project file (`.xcodeproj`) in the repo. To build:

1. Open **Xcode → File → New → Project → iOS → App**
   - Product Name: `BasketballAI`, Bundle ID: `com.yourname.basketballai`
   - Interface: SwiftUI, Language: Swift, Minimum Deployment: **iOS 16.0**
2. Drag all `.swift` files from `BasketballAI/` into the Xcode project (Copy items if needed)
3. Add `BasketballAI/Resources/Info.plist` to the project and set it as the custom Info.plist
4. Build & run on a **real device** — Vision body-pose detection does not work in Simulator
   - Minimum: **iPhone XS** or newer (requires Neural Engine for Vision inference)
   - Use **Release** build for better detection frame rate

No Swift Package Manager dependencies — uses only system frameworks (Vision, AVFoundation, Combine, SwiftUI).

## Architecture

Data flows one-way through four layers:

```
AVFoundation (CameraService)
    ↓ CMSampleBuffer per frame
ShotDetectionService          ← Vision VNDetectHumanBodyPoseRequest
    ↓ onShotDetected callback
SessionViewModel (@MainActor) ← owns CameraService + ShotDetectionService + StatisticsService
    ↓ @Published state
SwiftUI Views
    ↓ UserDefaults (JSON)
SessionStore
```

### Key design decisions

- **`SessionViewModel`** is the single source of truth for a live session. It wires `CameraService.frameHandler` → `ShotDetectionService.processFrame`, and `ShotDetectionService.onShotDetected` → shot confirmation UI. The 4-second auto-dismiss timer that defaults to `.missed` lives here.
- **Shot detection** (`ShotDetectionService`) is stateful: it tracks a wrist-Y buffer to identify the shooting phase (wrist rises above shoulder), finds the release peak, then fires `onShotDetected` after 2 descending frames. All computation runs on the camera queue; results are dispatched to `@MainActor`.
- **Court zone classification** (`CourtZone.classify`) uses a simple rule-based coordinate mapping. Coordinates are Vision-normalized (0=bottom, 1=top for Y). The 13-zone enum is the shared vocabulary between detection, heatmap, and statistics.
- **Persistence** is `UserDefaults` JSON (key: `basketball_ai_sessions`) via `SessionStore`. Sessions are upserted by UUID. No CoreData.
- **Biomechanics** are approximations — `estimateShotSpeed` uses simplified projectile physics with randomization, and court position estimation is a linear mapping that would need homography for production accuracy.

### File responsibilities

| File | Responsibility |
|------|---------------|
| `Models/Shot.swift` | `Shot`, `CourtZone` (13 zones + classification), `ZoneStats`, `ShotType`, `ShotResult` |
| `Models/TrainingSession.swift` | `TrainingSession` (stats aggregation, streak tracking, hot/cold zones) + `SessionStore` |
| `Services/CameraService.swift` | AVFoundation capture session setup and frame delivery |
| `Services/ShotDetectionService.swift` | Vision pose pipeline, biomechanics, zone classification |
| `Services/StatisticsService.swift` | Cross-session trends, `CoachingTip` generation |
| `ViewModels/SessionViewModel.swift` | Live session state, shot recording, service orchestration |

## Constraints

- **Portrait-only** — `UISupportedInterfaceOrientations` is locked to portrait; Vision coordinate system assumes this
- **Camera permission required** — `NSCameraUsageDescription` must be in Info.plist
- **arm64 only** — `UIRequiredDeviceCapabilities` requires `camera` + `arm64`
- All UI text is in **Chinese (Simplified)**; string enums use Chinese raw values (e.g., `CourtZone`, `ShotType`)
