# IndoorNav — iOS Indoor Navigation with iBeacons + Google Cloud Anchors

## Overview

Three-tab iOS app for indoor navigation using:

- **iBeacon ranging** (CoreLocation) for position estimation via weighted centroid trilateration
- **Google Cloud Anchors** (ARCore iOS SDK) for persistent AR waypoints shared across devices
- **ARKit** for real-time AR directional arrows and waypoint labels
- **Dijkstra pathfinding** on a hand-defined navigation graph

## Architecture

```
IndoorNav/
├── App/
│   ├── AppDelegate.swift       – App entry point
│   └── SceneDelegate.swift     – Window setup → MainTabBarController
├── Models/
│   ├── Beacon.swift            – iBeacon model + RSSI→distance helper
│   ├── NavigationGraph.swift   – Graph nodes, edges, Dijkstra
│   └── FloorPlan.swift         – Floor plan model + demo data
├── Services/
│   ├── BeaconScanner.swift     – CoreLocation ranging wrapper
│   ├── PositioningEngine.swift – Weighted centroid + EMA smoothing
│   ├── CloudAnchorService.swift– GARSession host/resolve wrapper
│   └── NavigationService.swift – Route state machine (Combine)
└── Views/
    ├── MainTabBarController.swift      – DI root; wires all services
    ├── FloorMapViewController.swift    – 2D zoomable map + path overlay
    ├── ARNavigationViewController.swift– AR camera + directional arrow
    └── BeaconListViewController.swift  – Live beacon RSSI debug table
```

## Setup

### 1. CocoaPods

```bash
cd IndoorNav
pod install
open IndoorNav.xcworkspace   # always open .xcworkspace, not .xcodeproj
```

### 2. Google Cloud API Key

1. Enable **ARCore API** in [Google Cloud Console](https://console.cloud.google.com/).
2. Create an iOS API key restricted to your bundle ID (`com.yourorg.IndoorNav`).
3. Replace `YOUR_GOOGLE_CLOUD_API_KEY` in `IndoorNav/App/Info.plist`.

### 3. Xcode Signing

- Open `IndoorNav.xcworkspace` in Xcode 15+.
- Set your Team in **Signing & Capabilities**.
- Change `PRODUCT_BUNDLE_IDENTIFIER` if needed.

### 4. Required Capabilities (already in Info.plist)

| Permission | Why |
|---|---|
| NSCameraUsageDescription | ARKit + QR scanning |
| NSLocationWhenInUseUsageDescription | iBeacon ranging |
| NSLocationAlwaysAndWhenInUseUsageDescription | Background ranging |
| NSBluetoothAlwaysUsageDescription | BLE beacon detection |

## Beacon Hardware

The demo uses UUID `F7826DA6-4FA2-4E98-8024-BC5B71E0893E` (Estimote default).
Edit `FloorPlan.demoGroundFloor()` or load your own config from JSON to match
your physical beacons.

## Placing Cloud Anchors

1. Walk to a beacon's physical location.
2. Move the phone around to build ARCore's visual feature map (~20 s).
3. Tap **Place Anchor** in the AR tab — the anchor is uploaded to Google Cloud.
4. The returned `cloudAnchorId` is logged to console; persist it in your
   `Beacon` models so other devices can resolve it on launch.

## Extending

- **More floors**: add more `FloorPlan` instances and a floor-selector UI.
- **JSON config**: serialize `FloorPlan` (all types are `Codable`) and load from a remote URL.
- **Kalman filter**: replace `PositioningEngine`'s EMA with a proper KF for smoother positioning.
- **Turn-by-turn voice**: use `AVSpeechSynthesizer` in `NavigationService` when `nextStep` changes.
