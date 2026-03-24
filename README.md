# Spank

Spank is a macOS SwiftUI app that listens to motion data from the Apple SPU accelerometer on supported Apple Silicon MacBooks and turns detected slap-like hits into themed audio responses.

The app is built around a simple idea: keep the main UI sandbox-friendly, and delegate hardware access to a privileged helper only when motion monitoring is actually needed.

## Features

- Apple Music-inspired desktop UI with theme-aware background colors.
- Four response modes: `pain`, `sexy`, `halo`, and `custom`.
- Live telemetry and event log for incoming motion data.
- Menu bar mini window for quick control without opening the main app window.
- Dock menu theme switching, including when the main window is minimized.
- Privileged helper registration flow for motion access on macOS 13+.
- Bundled audio packs plus custom-folder playback support.
- Speech fallback when no bundled clip is available for a mode.

## How It Works

`Spank` does not keep the full app running with elevated privileges.

Instead, it uses a small helper daemon that:

- registers through `SMAppService`
- opens the Apple SPU accelerometer interface
- streams telemetry back over XPC
- reports slap detections to the main app

The main app then:

- applies the active mode configuration
- chooses a response clip or spoken fallback
- updates the UI state, telemetry, and recent event log

## Modes

- `pain`: random protest / pain voice lines and bundled clips
- `sexy`: escalates response selection based on slap frequency
- `halo`: arcade-style death-call energy
- `custom`: plays clips from a user-selected folder

## Requirements

- macOS 13 or later
- A supported Apple Silicon MacBook with the Apple SPU accelerometer available
- Xcode with Swift 5.10 toolchain support

If the accelerometer is not available, the app will not be able to monitor motion data.

## Project Structure

```text
SpankApp/
├── App/                    # App entry point, Dock menu integration
├── Core/
│   ├── Audio/             # Audio playback and response rendering
│   ├── Detection/         # Sensor monitoring, slap detection, runtime engine
│   └── MotionAccess/      # Helper registration, XPC protocols, support types
├── Domain/Models/         # App models and configuration
├── Features/MainScreen/   # Main SwiftUI screen, menu bar UI, view model
├── Resources/Audio/       # Bundled clips for pain / sexy / halo
└── UI/Style/              # Themes, layout tokens, shared UI components

HelperTool/
├── Sources/MotionAccessHelper/   # Privileged helper executable
└── Support/                      # Helper plist files
```

## Build

Open the project in Xcode and build the `SpankApp` scheme, or use:

```bash
xcodebuild \
  -project SpankApp.xcodeproj \
  -scheme SpankApp \
  -configuration Debug \
  -derivedDataPath /tmp/SpankAppDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Running Motion Access

The motion pipeline depends on the bundled privileged helper.

On first setup, the app can prompt macOS to register the helper. Depending on system state, you may still need to approve the background item in:

`System Settings > Login Items`

For the most reliable registration behavior, run a signed build from `/Applications`.

## UI Entry Points

The app can be controlled from three places:

- the main window
- a compact menu bar window near the battery / Control Center area
- the Dock menu for quick theme switching

## Notes

- This is a macOS-only project.
- The helper architecture exists so the UI does not need to run as root.
- The app expects real hardware access; behavior in simulators or unsupported Macs will be limited.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
