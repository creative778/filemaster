# NEON RUSH — Development Plan

## Product direction
A mobile-first 3D neon street-racing game for Android, with online rooms and short competitive races.

## Technology
- Godot 4.4.1, GDScript, Compatibility renderer for broad Android support.
- Native Android APK export (no WebView wrapper).
- Node.js + WebSocket multiplayer relay, deployable with the included Render blueprint.

## Current prototype scope
- Procedurally generated oval neon track and low-poly sports car.
- Chase camera, throttle, brake, steering and nitro.
- Touch controls plus keyboard controls for desktop testing.
- Offline practice mode.
- WebSocket room join and opponent position snapshots.
- Android debug APK CI workflow.

## Milestones
1. Playable 3D vertical slice and Android export.
2. Deploy and test multiplayer server; improve room lifecycle and disconnect handling.
3. Add race countdown, checkpoints, laps, finish results and rematch.
4. Add garage, multiple cars, upgrades, player identity and persistence.
5. Add authoritative movement validation, anti-cheat, matchmaking and leaderboard.
6. Performance profiling on low/mid-range Android devices, audio, effects and accessibility.

## Online requirements
The client expects wss://neon-rush-server.onrender.com/race. The included render.yaml describes the service, but it must be deployed and its actual public URL verified before online play can work. Until then, offline practice remains available. The first server version is a prototype state relay, not a production anti-cheat or authoritative physics server.

## Release status
Prototype only. Do not describe this build as production-ready or Play Store-ready until multiplayer, device performance, security, signing, privacy and store compliance are tested.
