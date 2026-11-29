# HYDROXIDE legacy architecture preservation notes

> Snapshot inspected: `themike-fart/HYDROXIDE` main, tree `39f790fc3ace4c167444b9ecb8e287cf72de0ac4`.
> Working copy: `AE12IA/hollowed` main, pre-feature tree `c6b61f48e7edaaccf58b91213bbfffe99f628089`.
> This document is a source review, not a claim that the scripts are Studio-compatible or runtime-tested. Preserve the old files for provenance.

## Complete tracked-file inventory at inspected source tree

- `.gitignore`: allowlist of shipped source paths.
- `LICENSE`: GPL-3.0-or-later; upstream ownership and individual third-party licensing still require review.
- `README.md`: official repository move notice.
- `loader.lua`: place-dependent bootstrap that downloads/executes `ROGUE/rogue_ui.lua` or `ROGUE_BATTLEGROUNDS/rlb.lua` from `DEFAULT_RAW`.
- `hello_stella.lua`: game-specific character collection and external API/websocket/reporting integration. Do not copy tokens or telemetry patterns into normal games.
- `DEPENDENCIES/Library.lua`: Obsidian-derived GUI library; tabs, groupboxes, toggles, buttons, sliders, dropdowns, inputs, color pickers, key pickers, themes, animations, notifications, tooltips, registry, searchable UI, drag/resize, signal ownership and unload callbacks.
- `DEPENDENCIES/SaveManager.lua`: typed Toggle/Slider/Dropdown/ColorPicker/KeyPicker/Input serializers, configuration names, autoload, file-backed persistence and indexing through library `Toggles` / `Options`.
- `DEPENDENCIES/ThemeManager.lua`: built-in palettes, theme registry, theme pickers, custom theme persistence and color property updates.
- `DEPENDENCIES/Chatlogger.lua`: independent draggable chat window with resize/search, highlighted words, chat signals, saved position/size and explicit `Unload` / `Destroy`.
- `ROGUE/rogue_ui.lua`: 27,226-line monolithic Rogue application with 11 menu tabs, 135 `AddToggle` sites, world/player/trinket/ingredient/ore displays, input settings, config autoload, game-specific gameplay and executor bindings.
- `ROGUE_BATTLEGROUNDS/rlb.lua`: 14,243-line Battlegrounds application with 10 menu tabs, 82 `AddToggle` sites, similar service/utility/GUI design and its own client feature loops.

Git tree listing was complete (`truncated=false`). No non-tracked filesystem contents can be inferred from Git.

## Existing GUI / toggle design: DO NOT REINVENT

`DEPENDENCIES/Library.lua` lines ~3809-4026 implement `Funcs:AddToggle(Idx, Info)`, registered at `Library.Toggles[Idx]`.

- Defaults: `Text = "Toggle"`, `Default = false`, `Callback = function() end`, `Changed = function() end`.
- Groupbox: `Tabs.Visuals:AddLeftGroupbox("World ESP")` in Rogue around line 7994.
- The actual toggle comprises an invisible `TextButton`, a label, a rounded 32 x 18 switch and a rounded ball. Colors derive from `Library.Scheme` and the registry.
- `MouseButton1Click` calls `Toggle:SetValue(not Toggle.Value)`.
- `Toggle:SetValue` updates `Value`, renders the switch via `Toggle:Display()`, synchronizes optional key pickers, calls `Library:SafeCallback(Toggle.Callback, Toggle.Value)`, invokes `Changed` and refreshes dependency boxes.
- `Toggle:Display` applies palette colors and tweens the ball and text with `TweenService` / `Library.TweenInfo` (0.1 seconds, Quad Out). Disabled state is visually dimmed and ignores clicks.
- `Toggle:OnChanged(fn)` changes the listener; `Toggles.MyKey.Value` is read by the rest of the app.
- A typical Rogue binding is `group_misc_esp:AddToggle("TrinketEsp", { Text = "Trinket ESP", Default = ... })` followed by `Toggles.TrinketEsp:OnChanged(function() ... end)` (~7999).
- The new Chest ESP uses this same `AddToggle` function and `Callback` so OFF/ON changes control a real feature controller.

## Initialization / communication

- `loader.lua` selects which game script to run by `game.GameId`, fetching scripts from an external host. This repository's contents are NOT automatically executed from GitHub.
- Both main scripts load `Library.lua`, `SaveManager.lua`, `ThemeManager.lua` dynamically, register the library in shared state, expose `library.Toggles` and `library.Options`, then build tabs and groupboxes.
- Rogue initializes GUI around lines 7372-7398. Its Visuals World ESP group is constructed around 7994. Config and theme integration is around 20721-20722; config autoload around 20803-20807.
- `Library:OnUnload(fn)` registers teardown hooks; `Library:Unload()` disconnects owned signals and invokes callbacks (~1900-1918). Rogue's `utility:Unload` eventually invokes `shared.library:Unload()` (~1936).
- The application also implements `utility:Connection`, `utility:RemoveConnection` and `utility:Unload`. Features own their feature-specific connections and object registries.
- Most application state lives in `cheat_client.config`, `Library.Toggles`, `Library.Options`, `shared` and `cheat_client.feature_connections`. This arrangement is convenient but tightly coupled.
- Existing code relies on executor-only APIs (`getgenv`, `gethui`, `hookfunction`, filesystem functions, `loadstring`, etc.). These are unsuitable for normal Roblox Studio projects.
- `ThemeManager` uses `Library.Registry` to reapply styled properties. `SaveManager` persists control values using typed `Parser` entries and calls `SetValue` on load, which triggers toggle callbacks.

## Feature design decisions for Chest ESP

- Implement a scoped controller local to the Rogue UI script (no new remote loader and no duplicate toggle GUI).
- Toggle: `group_misc_esp:AddToggle("ChestESP", { Text = "Chest ESP", Default = false, Callback = function(enabled) chestEsp:SetEnabled(enabled) end })`.
- `ChestESP` controller exposes `SetEnabled(boolean)` and `Destroy()`.
- Acquire and destroy all own `Workspace.DescendantAdded`, `Workspace.DescendantRemoving`, `RenderStepped` and chest ancestry connections on ON/OFF.
- Display `BillboardGui` instances parented to player `PlayerGui`, using `Adornee` on a chest `BasePart`.
- Streaming support: track prefix-matching roots with delayed BasePart availability, listen for descendant additions and removals, discard stale adornments, and reacquire tracked models when parts reappear.
- Sort eligible chest distance once every ~0.15 seconds; give only the nearest 30 eligible chest objects a `Highlight`. Units remain studs although the requested display suffix is `m`.
- Bind `library:OnUnload(function() chestEsp:Destroy() end)` to cover script unload.
- The source script's original features and all old scripts remain untouched on the target repository's main branch until the proposed feature PR is merged.

## Compatibility and provenance

The Obsidian/Library and upstream fork have external ownership/licensing considerations. The original source includes third-party networking and executor-oriented behavior. Preserve source/author credit. The standalone Chest ESP visual pattern can be redesigned for a game you control, but do not assume the whole HYDROXIDE application is Roblox Studio-ready.

## Manual test plan (not executed in Roblox Studio)

1. With menu open, Chest ESP is OFF and creates no BillboardGuis or Highlights.
2. Enable once: existing `ChestPreset_` Models and Parts with BaseParts are labeled.
3. Add a matching Model first, add its BasePart later; it appears.
4. Insert an eligible chest after enabling; it appears without a reload.
5. Rename or remove chest objects and stream them out/in; no dangling GUI or Highlight.
6. Move camera near/far; labels update every ~0.15 sec; beyond 2000 studs indicators are hidden.
7. Spawn 31+ visible chests; nearest 30 receive Highlights, no more.
8. Repeatedly switch OFF/ON; no duplicate GUI, connections or outlines.
9. Unload the menu; all Chest ESP resources are destroyed.
10. Check other existing toggles, themes, save/load and ESP behaviors still work.

**Status:** Source inspection/static analysis only. No live Roblox client test or runtime performance measurement has been conducted.
