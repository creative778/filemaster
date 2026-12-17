# NEON RUSH

A mobile-first 3D neon street-racing game built with Godot 4.

## Current prototype
- Procedural 3D oval race track with emissive neon barriers.
- Low-poly sports car, chase camera, throttle, steering, brake and nitro.
- Touch controls for Android and keyboard controls for desktop testing.
- Offline practice mode.
- WebSocket room connection and live opponent position snapshots (multiplayer prototype).

## Build
Open the `game/` folder in Godot 4.4.1. The Android export preset is named **Android**.

GitHub Actions builds a debug APK and publishes it as the `neon-rush-android-debug` artifact.

## Online server
The Node.js WebSocket service is in `server/`. A Render Blueprint is provided in `render.yaml`. Deploy it and confirm the service URL before online multiplayer can connect. Update `SERVER_URL` in `game/scripts/main.gd` if the deployed hostname differs.

## Important
This is an early playable prototype, not a finished commercial game. Multiplayer currently relays player position snapshots; authoritative physics, anti-cheat, race rules, persistence, final 3D assets, audio, device profiling and production signing are still planned.
