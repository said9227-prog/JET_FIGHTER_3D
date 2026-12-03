# JET FIGHTER 3D — AL-AWNI LAB

A Godot 4 / GDScript Android jet-fighter prototype.

## Current prototype features
- 3D flight prototype with throttle, pitch, roll and yaw.
- Engine toggle, landing gear, flaps and air brake controls.
- Runway, airbase buildings, sky and clouds.
- Chase and cockpit camera toggle.
- Basic cannon and missile firing against a moving enemy aircraft.
- HUD for speed, altitude, throttle, fuel, ammunition and target status.
- Android export preset and GitHub Actions workflow.

## Important prototype limitations
This is a first playable prototype, not a finished commercial flight simulator.
Aircraft and environment visuals are primitive placeholder meshes. Flight dynamics are
gameplay-oriented approximations, not a certified aerodynamic simulation. The current
landing detection is simplified and needs in-engine testing and refinement. Audio,
high-quality licensed aircraft models, full radar, advanced enemy combat AI, and
multi-mission progression are not yet implemented.

## Open in Godot
Use Godot 4.4.1 stable. Open `project.godot`, then press Play.

## Keyboard controls
- I: engine on/off
- Shift / Ctrl: throttle up/down
- W / S: pitch
- A / D: roll
- Q / E: yaw
- Space: cannon
- M: missile
- G: landing gear
- F: flaps
- B: air brake
- C: camera

On-screen controls are provided for touch devices.

## Android build
The workflow is at `.github/workflows/android-build.yml`.
Push the project to a GitHub repository and run **Android APK Build**.
The workflow downloads Godot and export templates, installs Android SDK components,
then exports `build/JetFighter3D.apk` as an artifact.

The Android export may require further configuration depending on the exact Godot
export-template and SDK compatibility. Treat the first CI run as a validation step.

## License
Godot Engine is MIT-licensed. This project's original source code is provided under
the MIT License. Third-party assets are not included.
