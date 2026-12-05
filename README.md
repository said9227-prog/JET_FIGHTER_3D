# JET FIGHTER 3D — AL-AWNI LAB

Godot 4.5.1 Standard / GDScript / Compatibility renderer / Android.

## Asset-backed rebuild
- Military Surveillance Drone GLB (CC0 1.0).
- Modern Fighter Jet GLB (CC0 1.0).
- Airport Control Tower and Airport Terminal GLBs (CC0 1.0).
- Poly Haven Kloppenheim clear-sky 2K HDRI (CC0).
- A generated low-poly heightfield and runway layout; no primitive aircraft or buildings are used as the player/airport models.

Third-party download URLs and license register: `assets/ASSET_SOURCES.md`.

## Build
All Android exports run on GitHub Actions. No Android SDK, JDK, or Android Studio is required on the phone. The workflow downloads the assets, verifies GLB headers and minimum sizes, imports with Godot headless, runs a smoke test and exports the APK.

## Controls
Touch joystick, vertical controls, throttle, bomb and camera-mode switch. Keyboard controls are also supported by the flight controller.

## Important
The GLB models are static meshes from their providers; their moving propellers/control surfaces are not rigged in the supplied files. Flight is a gameplay simulation. A successful headless smoke test verifies import/startup only; real Android touch, visuals, frame rate and flight feel still require device testing.
