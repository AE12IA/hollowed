# HYDROXIDE Studio manual test plan

**Status: not executed.** Run inside a Roblox Studio test client in an experience/place you are authorized to edit.

1. With `TargetPlaceId` set to the current test place, press **Play**. Look for "HYDROXIDE / READY", then Home/Visuals/Settings. Confirm Home says Ready.
2. In a separate place with a different PlaceId, leave the original config unchanged: the loader must show "WRONG PLACE" and must not register features.
3. Create a Model called `ChestPreset_TestA` in Workspace and insert an Anchored BasePart; also create a BasePart `ChestPreset_TestB`. Ensure neither appears as an ESP before activating the toggle.
4. Click Visuals → Chest ESP once. Confirm two gold diamond Billboards and distance labels appear, with matching outlines.
5. Move the camera; labels must update roughly every 0.15 seconds. Check distance is **studs** (despite the requested "m" display suffix).
6. Place one chest more than 2000 studs from the camera. Confirm no label or outline for it.
7. Create 35+ distinct nearby chests. Count Highlight instances under chests: at most 30; nearest eligible should receive them. Roblox rendering may display fewer.
8. Add a `ChestPreset_` Model with no parts, then insert a Part later. Its GUI should appear after the Part is added.
9. Remove a chest's BasePart and re-add a new BasePart, or stream the model out and back in. The GUI should be rebuilt with the new Adornee and no orphaned previous objects.
10. Destroy or rename a chest; its GUI and Highlight should disappear.
11. Click OFF. Under PlayerGui, verify zero `HydroxideChestESP` Billboards; in Workspace, zero `HydroxideChestESPOutline` Highlights created by this feature.
12. Toggle ON/OFF ten times. Confirm no duplicate GUI objects or event responses and no rising connection/object counts.
13. Change Settings theme three times; verify sidebar and switch follow the palette. Cycle keybind and hide/reopen via key and H button.
14. Confirm minimization and dragging work, and notifications disappear. Confirm Home shows the actual Chest ESP ON/OFF state.
15. Confirm script destruction and session restart disconnect resources. Try with Workspace.StreamingEnabled active.
16. Confirm the full game still works and Studio Output has no Luau errors.

For automatic testing, a Roblox-internal test runner with an actual client world is needed. A text-only code check cannot prove any of these live behaviors.

## Fly regression tests (not executed)

17. Verify Fly starts OFF in Movement and Home, default speed 100, range 0–145, Chest ESP unaffected.
18. Enable Fly in an owned test place, confirm WASD camera-relative flight and Space/LeftControl vertical flight.
19. Turn camera while holding W; direction follows the camera. Release keys; hover without drift.
20. Adjust speed 0/50/100/145 while flying; no re-toggle required and the speed text must match actual movement speed.
21. Disable Fly; `HydroxideFlyLinearVelocity` and `HydroxideFlyAttachment` must be removed, humanoid state restored, and the per-frame Heartbeat listener disconnected.
22. Enable Fly 10 times with OFF between toggles; ensure only one LinearVelocity and one Attachment at a time.
23. Respawn while Fly is ON; old character constraints must disappear, new character should acquire controls. Replace HumanoidRootPart or Humanoid during testing and observe safe reattachment.
24. Enable Chest ESP and Fly simultaneously; ESP distance labels and nearest-30 Highlights continue updating.
25. Repeat the test using `loader.lua` / `standalone/hydroxide.lua` in a permitted client environment. Compare to the Studio module behavior and check console for errors.
26. For multiplayer experiences, verify server authorization and physics network ownership policies; client physics alone does not establish a secure feature.

## Orientation-stabilization regression (not executed)

27. With Fly ON, hold W while rotating camera left/right. The character should stay upright while yaw follows the camera heading; no continuous spinning or tilting.
28. Tilt the camera nearly vertical and release all movement keys. Character orientation should not jump or roll; it should hover stably.
29. Turn Fly OFF and inspect HumanoidRootPart: no `HydroxideFlyOrientation`, `HydroxideFlyAttachment`, or `HydroxideFlyLinearVelocity` may remain. Restore original Humanoid `PlatformStand` and `AutoRotate` state.
30. Repeat across respawns, speed changes, and while Chest ESP is enabled. Check Output for runtime errors and competing movement/character controllers.
31. If spinning persists, capture actual RootPart properties, constraint instances, Humanoid states, and a short video; code inspection alone cannot establish whether the game/server is overriding physics.

## Diagnostics regression (not executed)

32. Load via existing `loader.lua`; verify **Diagnostics** appears in sidebar, does not require F9, and shows the live `LocalPlayer.Character` path.
33. With Fly OFF, verify Fly state OFF and no live flight constraints on the character root.
34. Enable Fly, verify attachment, velocity, orientation indicators all show Y (if attached to current root). Verify speed matches slider changes in real time.
35. Observe velocity, orientation, Humanoid state and airborne timer. Screenshot before and after rubberbanding. Do not equate jump count to server anti-cheat proof.
36. Respawn; confirm diagnostic tracking resets to the new character and does not create constraints on its own.
37. Disable Fly; verify the Diagnostics panel does not change player movement or interfere with Chest ESP. Check for no duplicate Heartbeat listeners after rerunning the loader.

## Fly automatic shutdown regression (not executed)

38. Confirm Fly starts OFF and the Diagnostics safety text reads Inactive. Enable Fly; safety reads Monitoring, and speed/controls still work.
39. Trigger one genuinely large position jump after two seconds; verify Fly remains enabled. Repeat another large jump within 12 seconds; verify FeatureManager disables Fly, the switch returns OFF, and a HOLLOWED notification appears.
40. Verify disabling Fly destroys HollowedFlyAttachment, HollowedFlyLinearVelocity, and HollowedFlyOrientation and restores original Humanoid properties; Chest ESP remains unchanged.
41. Verify a second jump after more than 12 seconds does not combine with an old jump; and a jump during the first two seconds after enabling is ignored for shutdown.
42. Respawn/reload HOLLOWED; verify no stale safety history, no duplicated Heartbeat loops, and the standalone bundle matches Studio code.
43. Observe legitimate teleports separately to check for false positives. Do not equate any diagnostic jump with proof of anti-cheat or assume the safety cutoff prevents all recoveries/deaths.

## Two Fly controller comparison (not executed)

44. In an owned Roblox Studio test place, verify Movement shows both Fly and Classic Fly (Studio) toggles. Each starts OFF.
45. Enable Classic Fly and verify camera-relative WASD, Space ascend, Left Shift descend, idle hold, and 0-145 speed slider changes. Observe Humanoid states and movement in Diagnostics.
46. Enable regular Fly while Classic is ON and vice versa. Verify only one controller stays enabled, other toggle synchronizes OFF, and both cleanup mechanisms restore movement.
47. Respawn during both controllers. Verify the old avatar is cleaned and each controller reattaches to the new character without duplicate loops.
48. Test the standalone loader in an authorized live non-Studio client in the supported PlaceId. Verify Classic appears as enabled-capable and actually runs RenderStepped/direct AssemblyLinearVelocity rather than simply changing its switch color; regular Fly and Chest ESP continue working.
49. Verify enabling either Fly disables the other, the shared speed slider affects both, and diagnostics/status show the active controller. No live-game compatibility or server-side acceptance claims can be made from static checks. Runtime behavior remains untested.

## Classic Fly grounded/airborne investigation (not run)

50. With both Fly modes OFF, record Diagnostics Humanoid state, FloorMaterial, root Anchored, velocity and initial jump counters on a solid floor.
51. Enable Classic Fly and test separately: grounded WASD, ascent from floor, stationary airborne hover, airborne WASD, descent and landing. Use the same speed and durations in each run. Read F9 [HOLLOWED telemetry] state-transition and anomalous-position logs. Log FPS/ping separately.
52. Repeat the same matrix with Regular Fly. Track observed floor/state transition, whether the root is anchored and when large position jumps occur.
53. Repeat with no Fly controller and a normal jump to identify baseline state transitions. Treat FloorMaterial=Air as a local observation, not proof of server-side ground classification.
54. In an experience controlled by the testers, add a separate server-side timestamped position and network-ownership logger. Correlate with client logs using elapsed times and a clock-offset estimate. A client-only script cannot measure authoritative server position differences.
55. Only after the baseline is reproducible in the owned test place, evaluate a separate server-created support platform (server owns/validates it), then a server-authorized custom movement controller. Do not silently modify Classic Fly or claim a stability improvement without measured runs.
56. If any controller leaves an anchored root or unexpected objects/connections after disabling or respawning, treat as a cleanup defect and report it independently.

## Server-authorized Grounded Fly Experimental (not run)

57. In an owned Studio test place with default.project.json, ensure all three Movement toggles exist; Grounded is available only after the actual server service starts.
58. In a live test server, verify a non-allowlisted player is refused by the server (toggle stays OFF) and an explicitly allowed UserId receives the server-owned invisible, collision-enabled HOLLOWED_ServerGroundedPlatform.
59. Test grounded walk, normal jump, Space/LeftShift vertical requests, changing support offsets between -1.5 and +1.5, changing speed, and returning to normal controls after disable. Do not count unverified physics assumptions as test results.
60. With Grounded enabled, verify Diagnostics shows the experimental mode, local floor/state readings, jump counts, and unsynchronized server snapshot delta; inspect F9 [HOLLOWED grounded] logs for server floor/state.
61. Toggle Grounded -> Classic -> Regular -> OFF. Confirm exactly one controller enabled at a time; no platform remains after changing modes.
62. Reset character, die, disconnect, leave the support proximity envelope, disable session or unload server script. Confirm platform cleanup and UI state updates; normal movement/camera resumes.
63. In a separate live test instance without the server script, confirm Grounded is visibly unavailable and cannot create any local platform. Existing Regular/Classic/ChestESP still run unchanged.
64. For A/B/C comparison repeat grounded walk, takeoff, hover, airborne movement, landing and normal-jump baseline at fixed speed/conditions, noting local floor/state, large position jumps, approximate latency, and server snapshots. Never present unverified client/server gaps as exact reconciliation or anti-cheat evidence.

## Grounded Fly Experimental (Client) — live-client manual test matrix (not executed)

65. Join supported PlaceId and run standalone loader. Confirm Movement has three toggles and "Grounded Fly Experimental (Client)" is selectable without a server component. Confirm enabling it disables Regular and Classic.
66. With Grounded Client ON, verify one transparent, CanCollide=true, Anchored=true HOLLOWED_LocalSupport_Experimental Part appears under the character on **the client only**; confirm this is not a server-authenticated instance.
67. Walk, turn camera, jump and move up/down slopes. Check whether normal WASD and camera remain usable; note any undesirable interference. A local collider may introduce unintended local physics.
68. Change offset +/- and platform vertical follow speed. Inspect F9 [HOLLOWED local support] lines, Diagnostics FloorMaterial, state and "Grounded support test" row. Compare a non-Air FloorMaterial reading with the approximate contact indicator; do not infer server-side grounded status.
69. Disable Grounded, switch to Classic and Regular, respawn repeatedly, and destroy the GUI/session. Confirm no local support Part or Heartbeat connection remains.
70. Run the same 30-second grounded/airborne movement conditions with all three modes separately; record time until observed local correction, state, FloorMaterial, root position/velocity, and local jump counts. Do not equate any lack of rubberbanding with a validated server-side bypass.
71. If the experiment produces movement correction, clipping, stalled jumping, or controller conflicts, stop the test and report the behavior without attempting to defeat the server's validation.

## In-GUI diagnostics and event log (static checks only; runtime untested)

72. Open Movement and click the Diagnostics button; ensure it navigates to the existing Diagnostics page and that the page scrolls to the new live debug section and bounded event log.
73. With all controllers off, verify character loaded, state, FloorMaterial, root position, velocity, anchor state, controller OFF, and absence of local platform update every ~0.2 seconds.
74. Toggle Grounded Fly Experimental (Client), verify support existence/position, current offset, approximate feet-to-support gap and local contact candidate. Confirm the label explicitly identifies CLIENT ONLY rather than claiming server validation.
75. Switch to Classic and Regular separately. Verify enabling/disabling creates controller event entries, displays correct active mode and speed and does not change original Fly physics.
76. Walk, jump, enter Freefall, land and vary ground surfaces; confirm FloorMaterial and Humanoid state transition logs include timestamps, and latest transition updates in the live values.
77. Reset/respawn and disable Grounded Fly; ensure character and local platform creation/removal events appear, and the platform disappears. Missing root or Humanoid must display placeholders rather than crash.
78. Trigger ordinary large position changes in controlled test conditions; confirm jump event and existing detection counters update, and warning toasts are throttled.
79. Confirm event history caps at 100 entries and remains scrollable. Press Clear Logs; confirm empty log without changing actual controller state.
80. Press Pause Updates, verify numerical fields freeze but safety checks and event capture continue; Resume Updates restores live fields.
81. Press Copy Diagnostics where clipboard is available and check export contains live values, original diagnostics, and event history. With clipboard unavailable, verify selectable fallback TextBox appears and can be copied manually.
82. Close/destroy HOLLOWED GUI, reload and repeat; ensure event subscriptions and Heartbeat UI sampling do not duplicate.
83. No live Roblox, F9-restricted-client, clipboard, or respawn runtime test has been executed by the assistant; static integration checks are not a substitute.

## Manual Skywalker vs Classic comparison (not executed)

84. Open Movement > Diagnostics; scroll to FLIGHT COMPARISON / OBSERVATION ONLY. Verify three buttons and idle summary. Existing live debug and log remain visible below.
85. With all HOLLOWED Fly modes OFF, use a legitimately owned Skywalker class ability, press Record Skywalker; inspect time in air, longest air streak, Humanoid/floor events and anchored samples. Stop / Save and confirm Skywalker summary.
86. Enable existing Classic Fly and press Record Classic. Record the same metrics at a comparable movement duration and environment. Stop / Save and confirm Classic summary without changing controller behavior.
87. Verify Skywalker record cannot start while HOLLOWED Fly is enabled, and Classic record cannot start unless Classic Fly is enabled.
88. Verify the run automatically ends if the character respawns or a conflicting Fly controller is enabled; no extra flight or class state is ever set.
89. Trigger an abnormal client position displacement; ensure the current reference's jump count rises and its event includes duration and local floor/state.
90. Press Copy Diagnostics; verify both completed reference summaries and original diagnostic measurements appear. Manual labels do not imply ability activation or server acceptance.
91. No live Roblox client test or verified Skywalker-server telemetry has been performed by the assistant.

## Digging Spot ESP (not executed in live Roblox)

92. Under Visuals, confirm the new Digging Spot ESP switch is independent of Chest ESP; both may be enabled simultaneously.
93. Verify visible `DiggingPoint_...` Model/BasePart objects under Workspace/InterestPoints have mint-green distance labels and up to 30 nearest outlines within 2,000 studs.
94. Verify non-digging scripts such as `DiggingPointInteraction` are NOT highlighted solely because of their name; missing models/parts are handled without errors.
95. Walk between areas with streaming enabled; objects entering/leaving the client Workspace appear/disappear without duplicate markers.
96. Disable Digging Spot ESP, respawn and unload HOLLOWED; confirm all its local BillboardGuis/Highlights and connections are removed.
97. Confirm Chest ESP's gold labels, its 30-outline cap, and all three flight controllers continue unchanged.
98. No runtime test has been performed by the assistant; static integration checks only.

## Classic Fly Wings Visuals (not executed)

99. Open Movement and verify the separate Classic Fly - Wings Visuals (cosmetic) toggle is visible in the existing GUI.
100. Try enabling Wings Visuals while Classic Fly is OFF: the toggle should stay OFF and show a reminder to enable Classic first.
101. Enable Classic Fly, then Wings Visuals. Verify locally displayed cyan feathers follow the character visually; verify no game Skywalker assets, class values, humanoid states, velocity, physics constraints or server remotes are modified by the wings feature.
102. Disable Classic Fly. Verify Wings Visuals switches OFF automatically, the BillboardGui is removed and pulsing tweens stop.
103. Enable again, respawn, and verify old visuals and connections are removed; check fresh visual attachment once both modes are explicitly enabled again.
104. Use Disable All and close HOLLOWED; verify no leftover cosmetic BillboardGuis or connections. Chest ESP, Digging Spot ESP, Grounded Fly and the existing diagnostics remain unaffected.
105. No Roblox runtime or visibility test has been executed by the assistant; static integration checks only.

## WalkSpeed primary Movement replacement (not executed)

106. Reload standalone loader and open Movement. Verify primary row is **WalkSpeed**, not Regular Fly; Classic Fly and Grounded Fly toggles still appear.
107. Enable WalkSpeed with default target 16, inspect local Humanoid.WalkSpeed; move normally on ground and confirm camera/standard controls work.
108. Use speed slider to select other values within 0-145. Verify local Humanoid.WalkSpeed updates, diagnostics identify WalkSpeed instead of Regular Fly, and the GUI displays the correct active value.
109. Disable WalkSpeed and confirm the pre-enable Humanoid.WalkSpeed is restored. Repeat across character respawns and unload; no old Humanoid stays modified.
110. Enable Classic Fly after WalkSpeed. Verify WalkSpeed switches off first; Classic Fly still uses RenderStepped and direct root velocity and the shared slider updates its speed. Check that Wings Visuals continues to require Classic Fly.
111. Switch to Grounded Fly Experimental; verify it is separate and no two movement controllers remain enabled simultaneously.
112. Verify client-side speed changes do not claim server authorization. If the game restores speed or rejects movement, report that behavior instead of forging game-specific buffs.
113. Verify Chest ESP, Digging Spot ESP, diagnostics, Skywalker comparison tools and settings remain available. No live Roblox or visual run has been performed by the assistant.

## Shipwreck ESP (not executed in live Roblox)

114. Open Visuals; verify separate Chest ESP, Digging Spot ESP, and Shipwreck ESP toggles. Each can be enabled or disabled without affecting the others.
115. Enable Shipwreck ESP near visible `InterestPoints/Shipwreck_...` Model/BasePart objects. Confirm blue distance labels and up to 30 nearest outlines within 2,000 studs.
116. Confirm `ShipwreckInteraction` scripts under `Interactions/Button` are ignored, and models without physical parts do not cause errors.
117. Travel between streaming regions; verify arriving shipwreck targets are picked up and removed targets clean up labels, outlines and listeners.
118. Disable Shipwreck ESP and use Disable All. Confirm no `HollowedShipwreckESP` GUI or `HollowedShipwreckESPOutline` remains. Repeat after character respawn/unload.
119. Verify Chest/Digging ESP, WalkSpeed, Classic Fly, Wings Visuals, Grounded Fly and Diagnostics remain unchanged. Actual Roblox runtime validation is still required.

## Original HYDROXIDE Obsidian GUI migration (runtime NOT tested)

120. Reload live standalone loader. Confirm original Obsidian-style dark purple window, compact groupboxes, original-style switches and sliders, resizable window, searchable tabs and RightControl hide/show. Confirm it no longer displays the previous cyan dashboard.
121. Under Visuals, separately toggle Chest ESP, Digging Spot ESP and Shipwreck ESP. Confirm actual highlighting and toggle state reflect FeatureManager events.
122. Under Movement, toggle WalkSpeed, Classic Fly, Grounded Fly (Client), and Classic Wings Visuals; verify mutual exclusion where applicable, actual state and shared movement speed slider (0–145), and correct server-authority disclaimers.
123. Check that Wings Visuals still requires Classic Fly and auto-removes when Classic Fly is disabled; no game Skywalker ability is forged.
124. Open Diagnostics, move/jump/respawn, verify local position/velocity/state/floor/airborne/last-state events update about every 0.2s. Check local support telemetry, last-100 event buffer, Clear Logs, Copy Diagnostics, clipboard fallback, Pause/Resume and Skywalker/Classic manual reference controls.
125. Under Config, press Disable All, check every feature toggles OFF, then Unload and reload without duplicate windows or leftover connections.
126. Confirm no third-party icon code is downloaded or executed by the bundled GUI. No server scripts are deployed and no F9 is required.
127. NOTE: UI, appearance, widget lifecycle and Roblox runtime behavior have not been verified by the assistant. Static wiring checks are not a substitute for in-game QA. The original source includes separate game-specific tabs and icons that have not been ported.
