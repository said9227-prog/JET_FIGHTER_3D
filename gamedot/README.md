# gamedot — Drone & Jet Flight Game

A Godot 4.5.1 .NET project written in C#.

## Included
- Switchable FPV-style quadcopter drone and jet fighter.
- Four animated drone rotors and a separate jet silhouette.
- Throttle, pitch, roll, yaw, engine toggle and firing action.
- Chase camera, speed/altitude/power HUD and touch buttons.
- Lightweight low-poly training airfield and runway.
- Keyboard support for desktop testing.

## Controls
- W / S: pitch
- A / D: roll
- Q / E: yaw
- Shift / Ctrl: throttle up/down
- Space: fire
- Touch buttons: on-screen flight controls
- DRONE / JET FIGHTER: switch aircraft

## Open and run
Open this folder with the Godot .NET 4.5.1 editor. The regular non-.NET Godot editor cannot compile C# projects. Restore and build gamedot.csproj, then run Main.tscn.

## Prototype status
This is a first gameplay prototype. Aircraft visuals are lightweight placeholder geometry built from Godot meshes, not licensed real-world aircraft models. Flight behavior is arcade-style and needs in-engine tuning. Android export for Godot C# is experimental; this commit does not claim that an Android APK has been built or device-tested.

The project uses the Compatibility renderer and simple geometry to reduce GPU load on Android-class hardware.

## License
MIT
