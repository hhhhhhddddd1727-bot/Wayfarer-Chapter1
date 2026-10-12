# Wayfarer development rules

This is the editable Godot source repository, separate from synced project references.
Do not modify files in the parent project's `sources/` or its synced AGENTS.md.

- Work on one user-authorized milestone at a time. Milestone 5 is the current scope.
- Prioritize playable behavior; use built-in primitive geometry and reusable assets.
- Keep controller tuning in MovementConfig, action timings in CombatConfig/EnemyCombatConfig, controls in the ControlBindings autoload and content in JSON definitions; procedural environment helpers shared. CourtyardLayout is retained for regression fixtures.
- Preserve working systems. Add gameplay systems only when their milestone is authorized.
- Use Godot 4.7.2 standard/GDScript. Validate Forward+ visuals and a Compatibility fallback.
- Run `tools/verify.ps1 -GodotPath <console executable>` after gameplay changes; inspect logs for errors as well as exit codes.
- Keep GAME_DESIGN.md, PROJECT_STATUS.md and TEST_RESULTS.md accurate. Separate implementation, automated testing, visual inspection and untested behavior.
- Commit finished work locally. Never count export success as completion of the full adventure.
- Do not delegate to extra agents unless explicitly requested. Use concise progress reports.
- Ignore generated .godot caches, binaries and local test logs in Git.
- Configure static asset placement/scale/rotation before attaching EnvironmentCollision shapes. The helper bakes scale and uses unscaled top-level physics bodies; later geometry transforms require rebuilding the collider.
- Save schema changes require explicit version handling and persistence regression checks. Keep QA saves/settings under isolated user://test_runs paths.
- Revised Milestone 5 authorizes Chapter 1 expansion across village/forest/valley/shrine, rigged licensed characters, three enemy types and a chapter boss, 10-12 NPCs/quests, independent side quests, 12-18 treasures, movement repairs, compact HUD and 35-45 minute target. These are authorized scope, not implemented features. No later milestone is authorized. Record partial deliveries accurately; do not claim duration from accelerated scripted routes.

- Preserve the permanent Escape menu fallback. Gameplay inputs go through InputMap; prompts/help must read ControlBindings rather than default key text.
- Native combat evidence: tests/milestone4_capture.gd runs 19 checks per renderer; require its final result line, not exit code alone. A bounded run needs --quit-after 30000. Human combat feel cannot be inferred from scripted assertions.
- Keep combat effects bounded (12 particle bursts, 16 audio voices); do not use global time scale for hitstop. Test data must not become release content.
- Keep chapter content in JSON and AudioDirector's exported asset identities in data/audio_effects.json. Imported PCK directory listings differ from editor listings; never discover required sounds by enumerating resource directories.
- Audio WAV loop bounds count decoded sample frames, not imported/compressed bytes. Verify output through native mixer capture; headless stream existence does not establish audible playback.
- Save version 3 adds chapter flags. Accept/migrate versions 1 and 2 without repeating old rewards; restore gates before navigation, and never respawn a defeated one-time guardian.
- tools/verify.ps1 requires 857 headless assertions and a complete starting-sword gameplay-input route. Run native audio/graphical checks separately. Automated route speed is not a first-time human playtime estimate.
- Skinned player retains the existing visual/controller API. Root motion stays stripped; do not apply animation displacement on top of move_and_slide. AnimationPlayer custom speed and speed_scale multiply: set only one. Keep imported libraries private before altering tracks.
- Test fixtures that simulate default keys must apply defaults in memory or isolated test paths, preserving the user's actual remapped controls/preferences. World boundary changes must retain old progress and safely relocate saves caught inside newly added perimeter colliders.

- Active repair brief: 6d94c583-50dc-4329-b8e9-70845b2363be. Complete every phase; record status in GOAL_PROGRESS.md. Nine main and four optional quests supersede earlier smaller counts. Full goal remains active until actual acceptance/release verification.
- New Game enters Opening; input-route tests must exercise held skip or watch it. Keep Continue bypass. Include nested localization JSON and bundled font in exported resources. Phase 1 regression currently totals 888 assertions plus the retained gameplay route.

- Save V4 centralizes expanded persistent identities and independent optional quests. Preserve the explicit V1–V3 migration and legacy late-story route. Current verify.ps1 expects 968 assertions and the nine-main input route; optional normal-play and human timing remain separate QA.

- Current enemy repair adds 46 focused checks (1014 headless assertions in verify.ps1). Imported rigs use private animation libraries/materials; authored death clips finish before cleanup. Legal floor contacts must not be treated as pursuit obstacles. Preserve ordinary main quest input route; native captures use controlled fixtures and do not prove first-time duration.

- Combat VFX now has 15 fixed child nodes: 12 burst slots and three meshes (trail, blade edge/charge, impact ring); 12 bounded blade samples. verify.ps1 has 1094 checks. Tests observing node output must resume after process callbacks, not before SceneTree.process_frame node updates. Keep blade anchors on BoneAttachment and attack clip/contact clocks aligned.

- VowPuzzle retains the original ordered rune-prefix save field; no new save version is needed. verify.ps1 now includes 31 puzzle checks (1125 total). Puzzle fixtures use prepared story progress/placement and actual interaction inputs; the separate nine-main route covers ordinary movement and progression. Keep short relief captions readable and restored partial-state lights synchronized.

- verify.ps1 now includes eight presentation/lore checks (1133 total). Removing a UI button from inside its own pressed callback must detach and queue_free, never free synchronously. Bottom-anchored dialogue panels grow upward to accommodate optional buttons.

- Localization brings verify.ps1 to 1153 assertions. Add reviewed EN/zh strings for every new interface; translate templates and named values before formatting. Preserve English content/save identities. Configure LocalizedWorldLabel text before add_child; it captures its source at ready. Keep four side tracking controls inside the journal scroll area. Native source captures do not replace final EXE language validation.

- Minimap brings verify.ps1 to 1175 assertions. Share real path/river/actor coordinates and preserve discovery rules. Cardinal labels use map.* keys; never translate bare keyboard letters into directions. Read autoloads through get_node in reusable globally typed classes used by --script tests, which can compile before singleton names register. Map preferences remain backward compatible with preference format 1.

- Satchel brings verify.ps1 to 1201 assertions and saves to V5. Preserve V1–V4 migration, explicit weapon/badge choices and first-acquisition reward behavior. Bag refreshes must not auto-equip owned rewards after a deliberate unequip. Keep potion Use on the ordinary interruptible gameplay action. Validate equipment ownership, levels and selected-badge stamina bounds before restore.

- Forge brings verify.ps1 to 1221 assertions. Costs/scales are in data/forge.json; all damage previews and combat use Inventory.multiplier_for. Deduct complete transactions before emitting inventory changed. Paused forge sounds use an always-processing UI source. Prepared forge fixtures are distinct from obtaining the permit/resources through ordinary chapter input.

- World polish brings verify.ps1 to 1232 assertions. TreasureChest owns only appearance; chapter/expedition still own rewards and save identities. Back hinge/lid geometry must rotate upward. Camera snapshots ignore stale SpringArm readings until a new physics frame; preserve ordinary sweeps and smooth obstacle return. Native evidence is distinct from travel/reachability proof.

- verify.ps1 also runs chapter_playthrough.gd --all-content: real optional acceptance, pickups, all chests/NPCs/waystones, earned upgrades and disk restore. Navigation must check full capsule clearance at nodes and between them. Native paused-scene snapshots explicitly force an actual viewport draw; do not wait indefinitely for frame_post_draw. Preserve source keys when normalizing displayed English punctuation. Optimized route timing is not first-time human duration.

- 2026-10-12 user scope update supersedes earlier final-EXE requirements: skip Windows export, executable QA and Windows ZIP. Deliver committed source, accurate current documents, evidence and a verified source ZIP. Do not add an export QA bootstrap. Current full regression is 1232 checks plus both main/all-content routes; both native full-content routes passed. Preserve human pacing/performance limits; do not re-run unchanged complete suites merely to increase counts.

- 2026-10-13 user explicitly authorizes the grand 180-second opening and Windows
  integration, superseding the source-only export restriction for this delivery.
  Keep camera/cue content in data/opening.json; preserve held/remapped skip,
  Continue bypass, menu replay return and preference-controlled audio. Do not
  reveal the sacrificed child's identity or Vaelen's later identity. The opening
  regression now has 70 headless checks (1272 full assertions expected). Measure
  native duration without --fixed-fps; PCM silence is 107.4–110.4. Restore actual
  preferences/bindings after isolated QA. Record actual 3D renders and exported
  playback separately; no source-script QA bootstrap belongs in release content.
