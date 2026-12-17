# NEON RUSH — Professional Rebuild

## Branch safety
This rebuild is isolated on `neon-rush-professional-rebuild`. The existing `main` branch and the previous prototype branch are not modified.

## Honest baseline audit (2026-12-17)
The previous project is a small procedural Godot prototype, not an advanced racing game. The current implementation has a single script responsible for world generation, vehicle movement, camera, UI and networking. It has fixed-position touch UI, a pause/resume state bug, and a WebSocket join loop that can send repeated join messages before the server assigns an ID. Its online relay is not authoritative simulation. A successful APK export only proves packaging; it does not prove the game runs correctly on a phone.

## Product target
A polished landscape Android arcade racer with:
- A real-time 3D scene (not a static splash/track image).
- A controllable player vehicle with acceleration, braking, steering, traction, drift/handbrake and nitro.
- Stable chase camera with smoothing, look-ahead and speed response.
- Responsive touch controls laid out relative to safe screen bounds; keyboard/gamepad support for development.
- Complete menu, settings, pause/resume, countdown, race HUD, finish/results and restart flow.
- AI opponents and a complete offline race loop before multiplayer is enabled.
- A coherent visual identity: detailed track environment, lighting, materials, vehicle silhouette, road markings, scenery, particles and audio.
- Multiplayer only after offline gameplay and server lifecycle are independently verified.

## Technical direction
- Engine: Godot 4.x, GDScript, native Android export.
- Renderer: Mobile renderer where supported by the target devices; retain a Compatibility fallback if profiling requires it.
- Scene architecture: separate world/track, vehicle controller, camera rig, race manager, UI screens, input abstraction and networking modules.
- Physics: delta-time-independent vehicle model with explicit acceleration, braking, steering response, grip, drag and collision handling. Avoid pretending a simple position relay is production multiplayer.
- UI: anchors/containers and viewport-aware sizing; no hard-coded screen-edge coordinates as the sole layout strategy.
- Networking: disabled or clearly marked unavailable until a real server endpoint is deployed and tested. Offline race must never depend on network availability.

## Milestones and release gates

### 1. Runtime foundation
- Clean scene boot with visible 3D world, player car and working camera.
- No script errors or missing resources on Android.
- Portrait/landscape and multiple aspect-ratio UI checks.
- Pause/resume/restart state tests.

### 2. Playable offline vertical slice
- Responsive steering, acceleration, brake and nitro.
- Track boundaries and collision response.
- Race countdown, laps/checkpoints, finish detection and results.
- At least several AI opponents with track-following behavior.
- Stable frame pacing on a low/mid-range Android target.

### 3. Presentation
- Original/legally usable 3D vehicle and environment assets; consistent materials and lighting.
- Engine, tire, UI and race audio; restrained VFX.
- Garage and car selection after core handling is stable.

### 4. Multiplayer
- Deploy and verify a dedicated server before exposing online matchmaking.
- Room lifecycle, reconnect/disconnect, authoritative validation, interpolation and basic abuse controls.
- Two-device tests on separate networks.

### 5. Release validation
- Test APK installation and launch on a physical Android device.
- Record device model, Android version, resolution, frame rate and test results.
- Verify touch targets, safe areas, thermal behavior, crashes and offline behavior.
- Release only after all required gates pass.

## Non-negotiable verification rules
- CI success is an export check, not a gameplay pass.
- Never label an untested feature complete.
- Do not expose nonfunctional online buttons as working features.
- Do not replace gameplay with a static image or splash screen.
- Keep each milestone reviewable and reversible.
