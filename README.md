# HOLLOWED — Studio Edition

A new, connected **Roblox Studio-compatible** HOLLOWED client UI for **PlaceId `77356854247251`**.

This repository contains **new application code**, not a working copy of the old executor-oriented HYDROXIDE client. It borrows the original visual patterns (dark panel, Code typography, sidebar tabs, accent palette, 32x18 animated switch), without loading the old exploit code. The Studio version uses ordinary ModuleScripts; the optional standalone loader uses `game:HttpGet` and `loadstring`.

## Quick start: standalone loadstring loader

For a compatible client-side Luau execution environment that provides `loadstring` and `game:HttpGet`, launch the entire integrated application with:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
```

This loads `standalone/hydroxide.lua`, which bundles **the same FeatureManager, GameLoader, GUI and ChestESP source modules** from this repository into one executable chunk. The bundled modules do **not** call `require(script.Parent...)`. The Visuals → Chest ESP and Movement → Fly switches are connected to the single authoritative feature manager. The Fly speed slider updates the controller immediately.

- Runs **only when `game.PlaceId == 77356854247251`**. Check PlaceId, not GameId/universe ID.
- Displays HOLLOWED's Home, Visuals and Settings UI, with Chest ESP and Fly **OFF** initially.
- **RightControl** toggles the interface by default; the Settings tab can change this key.
- Re-running the loader cleans up the prior standalone session before opening another.
- Requires a client environment supporting remote Luau execution. Roblox Studio's normal LocalScripts do **not** allow `loadstring` as a standard client workflow; use the **Studio installation instructions** below for Studio.
- **Not runtime tested:** the loader, GUI and ESP are source-verified but still require a test in the target experience. Only use in environments you have permission to modify or run client code in.

Files: [loader.lua](loader.lua) and [standalone/hydroxide.lua](standalone/hydroxide.lua).

## Getting started

**Option A: Rojo.** Use `default.project.json` with Rojo to sync the project into your own Roblox Studio experience.

**Option B: manual import.**

1. In Roblox Studio, create `ReplicatedStorage > HOLLOWED` as a Folder.
2. Inside it, create `Config` and `FeatureManager` as **ModuleScripts**, using the respective `.lua` source.
3. Create `HOLLOWED > Shared > Maid` as a ModuleScript.
4. Create `HOLLOWED > Features > ChestESP` as a ModuleScript.
5. Create `HOLLOWED > GUI > MainWindow` as a ModuleScript.
6. Create `HOLLOWED > Main > GameLoader` as a ModuleScript.
7. Create a **LocalScript** at `StarterPlayer > StarterPlayerScripts > Hydroxide`, using `Hydroxide.client.lua`.
8. Set the target experience's **PlaceId** to the configured value by running it in the target place; the script intentionally declines to initialize elsewhere.
9. Press Play to test from a client. Use the Visuals tab to switch Chest ESP ON or OFF.

**Important:** `game.PlaceId` is *not* `game.GameId` (which identifies a universe). The loader checks **PlaceId** exactly, as requested. For a test place that you own, temporarily change `Config.TargetPlaceId` to that place ID and restore it for production.

A GitHub `/blob/` URL returns HTML, not code. Studio ModuleScripts depend on the Explorer hierarchy, but the separate `standalone/hydroxide.lua` bundle has those modules compiled together so the `loader.lua` entry point can run without the Studio hierarchy.

## Runtime architecture

```
StarterPlayerScripts/Hydroxide.client.lua
  ├─ verify game.PlaceId == Config.TargetPlaceId
  ├─ Main.GameLoader.Load(game.PlaceId)
  │    ├─ FeatureManager.new()
  │    ├─ manager:RegisterFeature("ChestESP", ChestESP.new())
  │    └─ manager:RegisterFeature("Fly", Fly.new())
  └─ GUI.MainWindow.new(manager, game.PlaceId)
       ├─ Home (live feature status, PlaceId, game title if API permits)
       ├─ Visuals (animated Chest ESP switch)
       ├─ Movement (animated Fly switch and speed slider)
       └─ Settings (theme cycle, hotkey cycle, hide, disable features)

ReplicatedStorage/HOLLOWED/
  ├─ Config
  ├─ Shared/Maid
  ├─ FeatureManager
  ├─ Main/GameLoader
  ├─ Features/ChestESP
  ├─ Features/Fly
  └─ GUI/MainWindow
```

The GUI **never manipulates ChestESP directly**. It calls `FeatureManager:SetFeatureState("ChestESP", ...)`; the manager invokes the feature controller and publishes `OnStateChanged`. The GUI updates its switch and Home status from that authoritative state.

## Chest ESP behavior

- OFF by default; enabling happens only by user action on the **Visuals** tab.
- Client-side matching of `Workspace` Models/BaseParts whose names begin with `ChestPreset_`.
- Detection of existing chests and new/streamed-in instances, including Models that get their parts later.
- Gold `BillboardGui` above chests, diamond and `Chest [distance]m` label. The number is **distance in studs**, although the requested display suffix is `m`.
- Hidden farther than **2000 studs**; nearest **30** eligible chests outlined with `Highlight`.
- Camera-to-chest distances refreshed approximately every **0.15 seconds**.
- Disabling destroys every ESP object and disconnects all feature-specific listeners.
- Feature manager cleanup and LocalScript destruction attempt to disable everything.
- Client can only see replicated/streamed-in chests; it cannot detect objects not available on the client. Roblox engine-level Highlight rendering limits or other scripts' Highlights can reduce the visible count.

## Fly movement

The **Movement → Fly** toggle is OFF by default and uses the existing rounded animated switch. Its speed slider ranges from **0–145** (default **100**), consistent with the original HYDROXIDE Rogue flight settings. Controls: **WASD** camera-relative horizontal direction, **Space** ascend, **Left Ctrl** descend. The feature uses `LinearVelocity` on an attachment to the current `HumanoidRootPart`, with frame-rate-independent velocity smoothing, zero drift when idle, and `CharacterAdded`/`CharacterRemoving`/humanoid replacement cleanup. Changing slider speed calls `FeatureManager:SetFeatureSpeed("Fly", speed)` rather than touching the feature directly.

This is a **client-side controller**. In a legitimate multiplayer experience, the game creator must establish appropriate server-side permissions and movement validation. No server-authoritative bypass or unrestricted flight for arbitrary players is provided. If the server controls physics/network ownership, movement may be limited.

Reference: original upstream `ROGUE/rogue_ui.lua` flight switch/slider around lines 8578–8641 and `start_flight_rendering` around lines 21800–21944. The upstream implementation writes `AssemblyLinearVelocity` and sometimes anchors the root; the Studio module instead owns/destroys `LinearVelocity`/`Attachment` for cleaner lifecycle management. No original noclip/auto-fall behavior has been ported.

## Interface & settings

Visual references inspected from original `themike-fart/HYDROXIDE`: `DEPENDENCIES/Library.lua` `Funcs:AddToggle`, `Window:AddTab`, `Library:Notify`, `Library:MakeDraggable`, and `DEPENDENCIES/ThemeManager.lua` built-in palettes. New code reproduces the appearance and callback semantics with normal Studio APIs rather than copying the executor-only library wholesale.

- Home, Visuals, Movement, Settings sidebar sections.
- Dark UI; Default, Nord, Dracula theme cycling.
- Animated rounded Chest ESP switch (0.1-second Quad Out transitions).
- Mouse/touch draggable window, minimize, hide, reopen via H button or keybind.
- Change keybind between RightControl, F4 and F6.
- Notifications after feature/settings changes; error and loading states.
- Settings are session-local (not persistent); there is no misleading fake persistence control.

## Verification

A source-level API/architecture review and GitHub integrity checks can be performed outside Roblox. The Fly controls, cleanup, respawn handling, and Chest ESP interaction have not been tested in an actual Roblox client. **No live Roblox Studio or target game runtime testing has been performed.** Use [tests/MANUAL_TEST_PLAN.md](tests/MANUAL_TEST_PLAN.md) for reproduction steps.

## Licensing and provenance

This is newly written Studio-compatible code inspired by HYDROXIDE's GUI conventions. The original source reports GPL-3.0-or-later; **verify its full licensing and third-party provenance** if importing any original source files. This project does not redistribute the old `DEPENDENCIES/Library.lua` or feature scripts.

## In-game Fly Diagnostics (no F9)

Open the existing HOLLOWED GUI, then select **Diagnostics** in the sidebar. The read-only panel updates every ~0.25 seconds and displays the actual `LocalPlayer.Character` path, root availability, Fly ON/OFF state, current selected speed, presence of HollowedFly attachment/velocity/orientation constraints, root position, linear velocity, orientation, Humanoid state/PlatformStand, continuous client-observed airborne time and large position-jump count. It does not alter movement, open the developer console, inspect hidden server scripts or prove anti-cheat. A jump counter event may reflect teleporting, streaming, or other physics corrections: do not infer server actions from it alone.

To investigate rubberbanding, record a screenshot of the **Diagnostics** tab before and after the character is repositioned. Screenshots of the Roblox Studio server movement code are needed to confirm server-side validation in an experience you control.

## Fly safety cutoff

HOLLOWED observes large, anomalous client-side position changes during flight. When **two** large jumps occur within **12 seconds** after a **2-second enable grace period**, the existing FeatureManager is asked to disable Fly and the GUI displays `Fly stopped: repeated position jumps detected`. The Diagnostics tab keeps the jump count and shows `Fly safety: Stopped: repeated jumps`. The check resets its short-term jump history when Fly is enabled, disabled, or the character changes; a single suspicious jump is never sufficient. This safety mechanism **does not detect or bypass anti-cheat**, cannot guarantee prevention of a death/recovery screen, and may register legitimate large teleports as anomalous. Client-side telemetry is not proof of server-side correction. Fly may be re-enabled manually.

## Two Fly controls (live and Studio comparison)

**Movement** now shows two Fly toggles: **Fly** (the existing LinearVelocity / AlignOrientation implementation) and **Classic Fly** (original-style RenderStepped and direct AssemblyLinearVelocity control). The Classic implementation lives at `Studio/ReplicatedStorage/HYDROXIDE/Features/FlyClassicStudio.lua`, is registered alongside regular Fly on the supported live PlaceId and in Studio. The live standalone bundle contains the actual Classic controller and GUI toggles. Both toggles use the same style, only one controller may be enabled at once, and the speed slider adjusts both. In a Studio-owned test place, the bootstrap also accepts the place for comparison. Classic Fly uses Left Shift to descend (matching the original); current Fly continues to use Left Ctrl. The Studio comparison can anchor the root at idle and unanchors/restores it on Disable; verify against a disposable test avatar.

This setup compares client-side movement controller behavior; it does not change or bypass a server's movement validation and successful client enablement does not guarantee accepted server movement. Live testing requires permission from the experience operator.

## Grounded Fly Experimental (server-authorized, isolated prototype)

A third Movement toggle, **Grounded Fly Experimental**, is available only in an experience that **installs** the matching server script. **Classic Fly and Regular Fly are unchanged.** This is a genuine server-owned, invisible, collision-enabled support Part; the client cannot spawn it by loading the standalone bundle. The server alone creates, positions, and destroys it. The controller does not fake `FloorMaterial` or change the Humanoid's state.

To set up **your own Roblox experience**:

1. Import the Rojo project (`default.project.json`) into your own test place. It installs `Studio/ServerScriptService/HollowedGroundedFly.server.lua` under ServerScriptService and the HOLLOWED modules/GUI under ReplicatedStorage and StarterPlayerScripts.
2. For a separate *published* test place, add its numeric PlaceId to `AdditionalTestPlaceIds = { YOUR_TEST_PLACE_ID }` in `Studio/ReplicatedStorage/HYDROXIDE/Config.lua`. The existing standalone entrypoint is still intentionally restricted to the configured target PlaceId; install the Rojo bootstrap in your owned test place instead.
3. In the server script set `ALLOWED_USER_IDS = { [YOUR_NUMERIC_USER_ID] = true }` for explicitly authorized live-server testers. By default **only Roblox Studio** permits testers automatically (`ALLOW_STUDIO = true`); the live allowlist is empty. Never put authorization rules in a LocalScript or trust a client-supplied UserId.
4. Publish your own test experience with that server script and the HOLLOWED client files installed, then join as an allowlisted tester. The third toggle should be selectable. If the server service is absent, the third toggle remains disabled and visibly says **server required**. The regular standalone loader does not deploy any server code, and does not create local fake platforms.
5. Use the existing Movement speed slider (experimental vertical support speed capped to 60 studs/sec server-side) and the separate support offset +/- controls (-1.5 to +1.5 studs, 0.25 steps). WASD uses Roblox's normal Humanoid controls. Space/LeftShift send vertical support commands validated by the server.
6. Turn off Grounded Fly to destroy the support. Server also destroys it when the character is removed, dies, leaves a 14-stud proximity envelope, or the player disconnects. Only one of Regular, Classic, or Grounded controllers may be enabled in the GUI.

**Experimental physics limitations:** An anchored platform is repositioned by the authorized server on Heartbeat to remain beneath the player's root. Vertical motion attempts to raise/lower this real support surface; whether the physics solver carries the character smoothly depends on rig, latency, collisions, and network ownership. This has **not** been verified as a working flight or rubberbanding solution. The experiment intentionally does not continuously teleport the character, spoof ground state, or modify third-party server validation.

**Telemetry:** The existing Diagnostics page still records local Humanoid state, FloorMaterial, velocity and categorized large jumps. With Grounded mode active it additionally shows the difference between a recent server root-position snapshot and the client position at receipt. This **is not a time-synchronized measurement**; latency contributes to the difference. Compare tests at the same speed, place, duration, and approximate latency. Server snapshots are only available from the installed authorized server.

The server-side script is **not part** of `standalone/hydroxide.lua`. Merely executing the GitHub loader in an unrelated live game cannot install, authorize or run server-owned platforms.

## CI/CD: build and publish a dedicated Grounded Fly test place

A manual GitHub Actions workflow lives in [`.github/workflows/publish-grounded-test.yml`](.github/workflows/publish-grounded-test.yml). It builds `default.project.json` using Rojo 7.7.1 into a complete `.rbxlx` place artifact. **The build-only path is the default and needs no Roblox credentials.** No deployment occurs on push.

To publish without opening Studio each time:

1. Create a **dedicated, empty Roblox test place** that your account has permission to publish to. This Rojo project is **not the original game's full world**: publishing it will replace the target place's entire content with the minimal test place. Never point it at production.
2. In GitHub repository **Settings → Environments**, create an environment named `roblox-test`. Require approval if desired, and restrict it to the main branch. Set environment variables `HOLLOWED_TEST_UNIVERSE_ID` and `HOLLOWED_TEST_PLACE_ID` to the numeric IDs of your **dedicated test experience**. The test PlaceId must **not** be `77356854247251`; the workflow explicitly refuses that ID.
3. Create an authorized Roblox Open Cloud API key for the destination experience, with Place Management write access (`universe-places:write` for the chosen v1 publishing endpoint). Store it as the `ROBLOX_OPEN_CLOUD_API_KEY` **environment secret** in the `roblox-test` environment. Do **not** commit the credential.
4. Configure `ALLOWED_USER_IDS` in `Studio/ServerScriptService/HollowedGroundedFly.server.lua` with the numeric UserId of authorized live testers. It is intentionally empty by default; automatic authorization is Studio-only.
5. For a different test PlaceId, add it to `AdditionalTestPlaceIds` in `Studio/ReplicatedStorage/HYDROXIDE/Config.lua` before building. Use the embedded `StarterPlayerScripts` bootstrap in the test place, rather than expecting the standalone loader to install server code.
6. In GitHub **Actions → Build and publish authorized Grounded Fly test place → Run workflow**, first leave `publish` unchecked to verify and download the build artifact. Once the artifact is verified, rerun with `publish` checked and enter the exact confirmation `PUBLISH_MINIMAL_TEST_PLACE`.

This workflow publishes using Roblox's `POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Published` endpoint. A valid API key **does not** grant extra Roblox ownership or developer permissions. Errors and missing permission stop deployment. The GitHub workflow does not modify any existing Regular Fly or Classic Fly controller.

**Important:** This repository has no production map/terrain/assets source. Do not use this minimal Rojo build to publish over an existing production place or a populated testing place you need to preserve. To preserve an existing place, source-control the complete place before building/publishing it.

## Live-client Grounded Fly Experimental (Client)

**Current Movement behavior:** The third toggle now runs the independent `Studio/ReplicatedStorage/HYDROXIDE/Features/GroundedFlyClient.lua` module, **without requiring `HollowedGroundedFly.server.lua`**. This supersedes older paragraphs describing the third toggle as always server-gated. The separate server-authorized controller and deployment workflow remain in the repository for owned experiences but are **not used by this live-client toggle**.

The client-only test creates one local, invisible, anchored, collision-enabled `HOLLOWED_LocalSupport_Experimental` Part and follows the LocalPlayer's root in Workspace. The Part has `CanCollide=true` but **is not server-replicated and cannot establish authoritative contact**. The client controller never changes the character's CFrame, root velocity, Humanoid state, or server movement rules. It is an experiment in **local contact detection**, not a guaranteed flight mechanic. Normal WASD / camera control is left to Roblox, and Space remains the ordinary jump action. The existing speed slider adjusts the platform's vertical follow-speed; the separate +/- offset controls adjust the relative support height from -1.5 to +1.5 studs.

The local platform is destroyed on disable, character removal or respawn, and session cleanup; it is recreated for a newly available character while the toggle remains ON. A dedicated Diagnostics row reports the **local** FloorMaterial plus an approximate support proximity indicator. F9 prints local Humanoid state / FloorMaterial transitions with an explicit CLIENT ONLY label. Approximate proximity is **not proof** of solver contact; the authoritative server's contact and position remain unknown.

Both existing Fly controllers remain unchanged and mutually exclusive with the local experiment. The older server-enabled implementation `GroundedFlyExperimental.lua` and `Studio/ServerScriptService/HollowedGroundedFly.server.lua` stay separate and are not overwritten. Use that approach only when a controlled experience actually installs the server component. A client-only support cannot be assumed to prevent server-side position corrections.

**Testing status:** Static integration checks only; no live Roblox runtime validation has been performed by the assistant.

## In-GUI Movement Diagnostics (no F9 required)

Under **Movement → Diagnostics**, the existing Diagnostics page now contains the original telemetry **plus** a scrollable live debug panel and event log. The button at the top-right of the Movement panel opens it; the original sidebar Diagnostics navigation remains available.

The **LIVE DEBUG / LOCAL CLIENT** section refreshes approximately every **0.2 seconds**: character loaded, Humanoid state, FloorMaterial, root position, AssemblyLinearVelocity and Anchored, Grounded Fly Client enabled, local support existence/position, offset, approximate contact candidate, feet-to-platform distance, active controller, selected speed, local ground/air and latest state transition. The client support module exposes these as read-only data via `GetDebugInfo()` and FeatureManager. None is server-authoritative.

**EVENT LOG / LAST 100** captures timestamped controller on/off events, character spawn/respawn, FloorMaterial/state changes, local support appearance/removal and proximity, unexpected client position jumps, plus UI errors and warnings. Older entries are removed after 100. Key notifications are throttled to avoid repeated toast spam. Every observation is made client-side, regardless of whether the Roblox F9 console is accessible.

Controls: **Clear Logs**, **Copy Diagnostics**, **Pause Updates/Resume Updates**. Clipboard is attempted only when `setclipboard` or `toclipboard` exists; otherwise a focusable/selectable multiline text box displays the complete snapshot for manual copying. Pausing freezes *displayed numerical fields* but allows collection of event logs and the original movement safety monitor to continue. Connections are owned by the window's Maid and disconnected on destruction.

This feature does not alter Regular Fly or Classic Fly physics, does not move the character, and cannot determine the server's accepted ground contact or root position. The local platform is an experimental client-only part.

## Skywalker vs Classic Fly — read-only comparison

The existing **Movement → Diagnostics** page now includes **FLIGHT COMPARISON / OBSERVATION ONLY** with three buttons: **Record Skywalker**, **Record Classic**, and **Stop / Save**. This mode does **not** activate Skywalker, change a class, forge ability state, modify Humanoid properties, or alter either Fly implementation.

For a real Skywalker test, use a character who legitimately has that ability, keep all HOLLOWED Fly controllers **OFF**, activate the Skywalker ability normally through the game, and then choose **Record Skywalker**. For Classic, enable HOLLOWED Classic Fly normally and choose **Record Classic**. Stop/save each run to see side-by-side totals and include them in the **Copy Diagnostics** export.

Each manually labelled run collects elapsed duration, approximate client-observed cumulative airborne time, longest continuous observed Air interval, number of large client position changes, root Anchored count versus samples, and final Humanoid state / FloorMaterial. Events are logged with the chosen reference label. Sampling uses the existing ~0.25-second diagnostics cadence. A run stops automatically if the character changes, Classic Fly is switched off during a Classic run, or a HOLLOWED Fly controller is enabled during a Skywalker reference. **The tool cannot verify Skywalker ability activation; the label is manually selected.** Neither run measures server authority or proves why movement is accepted/rejected.

The comparison appears above the existing bounded event log in the scrollable diagnostics page. Existing diagnostics, client-only grounded test, and both Fly controllers remain unchanged.

## Digging Spot ESP

A second **Visuals → Digging Spot ESP** toggle is independent of Chest ESP. It detects streamed `Model` and `BasePart` instances named `DiggingPoint_...` (as shown under the game's `InterestPoints` folder), and applies a mint-green diamond distance label and up to 30 nearest outlines within 2,000 studs. The feature mirrors Chest ESP's periodic update, streaming add/remove handling, and disable/respawn GUI cleanup. It does not activate digging interactions, collect loot or change world objects. The server may not replicate distant digging points to the client under StreamingEnabled; only locally present instances can be shown.

The implementation is `Studio/ReplicatedStorage/HYDROXIDE/Features/DiggingESP.lua`, registered in GameLoader and bundled into `standalone/hydroxide.lua`. Regular Fly, Classic Fly, Grounded Fly, and Chest ESP are unchanged.

## Classic Fly — Wings Visuals (cosmetic only)

Under **Movement**, enable **Classic Fly**, then switch on **Classic Fly - Wings Visuals (cosmetic)**. The separate `ClassicWingsVisuals.lua` feature draws a lightweight, local cyan feather silhouette attached visually to the character using a `BillboardGui`. Feather transparency subtly pulses. The effect follows the character and is removed when its toggle turns OFF, when Classic Fly is disabled, or on character removal; the feature reattaches to a respawned character only while Classic Fly is actually active. Pulse tweens and event connections are cleaned up.

This is **original HOLLOWED-made artwork**, not a clone of the game's `SkyWalkerWingsModel`, `Typhoon Wings` skill, or an animation asset. Since the Skywalker animation ID and reusable asset structure have not been verified, no game animation track is played. It does **not** change class values, call ability remotes, create movement forces, modify Classic Fly, or make the game server recognize a Skywalker ability. Flight rules and rubberbanding remain unchanged. The visual option is intentionally unavailable while Classic Fly is OFF.

## WalkSpeed (replaces the Regular Fly control)

The primary Movement toggle is now **WalkSpeed**, with a default target of **16 studs/sec** and a shared 0-145 adjustment slider. The new `Studio/ReplicatedStorage/HYDROXIDE/Features/WalkSpeed.lua` feature writes the local `Humanoid.WalkSpeed` property, saves the previous value, restores it when disabled, and reattaches to a respawned character. This is a **client-side control**, and the game server may override or reject the requested movement speed.

The original HYDROXIDE Rogue Lineage source instead adds an `IntValue` called `SpeedBoost` under `Character.Boosts`; that mechanism is game-specific, so HOLLOWED does **not** create fake `Boosts` or `SpeedBoost` values. It provides the native Roblox WalkSpeed equivalent rather than pretending to change a server-authorized buff.

**Scope:** Only the former Regular Fly GUI slot and its feature registration were replaced. Original Classic Fly, Grounded Fly Experimental (Client), Wings Visuals, both ESPs, and diagnostics remain available. The old `Features/Fly.lua` source file is retained for reference but is no longer registered or bundled as the primary Movement controller. The movement slider also adjusts Classic/experimental speeds when manually changed, retaining previous shared-slider behavior.

## Shipwreck ESP

Under **Visuals → Shipwreck ESP**, a third independent world-ESP toggle highlights client-visible `Model` and `BasePart` instances beginning with `Shipwreck_`, as observed under `InterestPoints` (for example `Shipwreck_367019`). Each marker has a blue diamond and a `Shipwreck [distance]` label. The nearest 30 eligible targets get outlines within 2,000 studs. The feature follows the Chest/Digging ESP architecture and handles Workspace streaming, disable and unload cleanup.

The detector targets **shipwreck location objects**, not `ShipwreckInteraction` scripts. Models must have a BasePart for position-based markers. It works independently from Chest ESP and Digging Spot ESP, and neither activates interactions nor retrieves treasure. With StreamingEnabled, only replicated/client-loaded locations can appear.

Code: `Studio/ReplicatedStorage/HYDROXIDE/Features/ShipwreckESP.lua`, registered through `GameLoader.lua` and included in `standalone/hydroxide.lua`. No movement controllers were changed.

## Original HYDROXIDE Obsidian UI (default)

HOLLOWED's **default** interface now uses the **original HYDROXIDE `DEPENDENCIES/Library.lua` UI component implementation** (the Obsidian-style window), rather than the previous cyan dashboard. Source: `Studio/ReplicatedStorage/HYDROXIDE/GUI/ObsidianLibrary.lua`, adapted from `themike-fart/HYDROXIDE`. The library's tabs, groupboxes, switches, sliders, typeface, 780x600 resizable window and purple-accent theme are used directly. The new `ObsidianMainWindow.lua` adapter maps HOLLOWED's actual FeatureManager states to those controls, including **Chest ESP, Digging Spot ESP, Shipwreck ESP, WalkSpeed, Classic Fly, local Grounded Fly, cosmetic Wings**, local Diagnostics, and manual Skywalker/Classic observations.

The old `GUI/MainWindow.lua` dashboard is retained in source for comparison but **is no longer the default** in the standalone bundle or Studio bootstrap. Original movement features and ESP controllers are unchanged by this UI replacement. The standalone `standalone/hydroxide.lua` embeds the modified original Obsidian library and new adapter locally—no dependency on an external icon loader.

**Changes versus upstream:** Window is titled HOLLOWED; only the HOLLOWED-supported tabs/features are populated; the upstream dynamic icon loader (`loadstring(game:HttpGet(...))`) and automatic file/asset downloads are disabled to prevent fetching executable code at startup. As a result, some original icon glyphs may be absent. The broader original HYDROXIDE game-specific tabs/features are not reproduced because HOLLOWED doesn't implement them. Exact pixel equivalence across Roblox viewport scales and font availability is unverified. The underlying UI framework, components, geometry, controls, palette, and layout style are from the upstream source.

**Diagnostics:** Available as a tab in the new UI, including character, velocity, FloorMaterial, current controller and airborne state; local grounded support snapshot; bounded last-100 event history and export; pause/resume; and the manual Skywalker versus Classic comparison. The visible event feed shows its newest ten entries to fit original compact groupboxes; Copy Diagnostics includes the last hundred. Clipboard fallback provides a selectable text input. All values remain client-only.

**Licensing:** The upstream HYDROXIDE dependency is licensed GPL-3.0-or-later; its source and copyright notice are preserved, and `LICENSE` includes the upstream GPL text. Redistributors should comply with the applicable GPL requirements.
