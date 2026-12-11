# Wayfarer — Grand Opening update (2026-10-13)

Current drama candidate: builds/Wayfarer-GrandOpening-DramaPass.exe. Its rupture
and farewell changes, native test scopes and actual renders are recorded in
evidence/grand-opening/drama-pass/README.md. The broader visual/Chapter 1 goal
remains active; older ArtPass packages below are preserved checkpoints.

Chapter 1 now starts with a 180-second animated 3D introduction to Valedorn, the
Heartfire and the Night of Silence. New Game watches/skips into gameplay;
Continue bypasses it. Hold your remapped Interact key or Escape, or click Skip
cinematic. Replay opening cinematic returns to the main menu. EN/zh narration
and subtitles follow the saved language; Music/SFX/Master settings apply.

Latest architectural checkpoint: builds/Wayfarer-GrandOpening-ArtPass.exe.
The art pass improves the capital's river wards, masonry, gables and hall lighting;
character/art acceptance remains open. Source: import project.godot
with Godot 4.7.2 standard/GDScript and press F5. Archives and final evidence are
listed in CINEMATIC_RELEASE.md and evidence/grand-opening/VALIDATION.md.
The wider overhaul and later chapters are not claimed as part of this opening
update. The following sections preserve the prior source-only handoff.

---
# Wayfarer — Chapter 1 source delivery

The Silence of the Windward Bells is a playable fantasy adventure chapter in the
existing Wayfarer project. Nine connected main quests and four optional quests
take the wanderer from Fernhollow through the forest, river valley, watchtower,
seal cave and shrine, then home after confronting the Bellkeeper.

This delivery contains the Godot source, assets, tests, documentation and rendered
evidence. Windows executable export and release testing were explicitly skipped
at the user's request on 2026-10-12. Earlier executables are not this source delivery.
The larger planned 2–3-hour adventure remains outside this milestone.

## Run the source

1. Extract the source ZIP into a writable folder, or use this repository.
2. Import `project.godot` in Godot **4.7.2 standard/GDScript** and let asset import finish.
3. Press **F5** to run the complete game.
4. Choose **Begin adventure** for the new nine-quest story and cinematic, or
   **Continue** for an existing save. Meet Esme beside the Fox & Fern in the village.

No Blender, plugins or asset download is required to play. All runtime models,
textures, fonts and audio are included. For an OpenGL fallback, start Godot with
`--path <project-folder> --rendering-method gl_compatibility`. Forward+ is the
default; choose Low quality in Settings if necessary.

## Controls and progression

WASD/mouse move and orbit; Space jumps; Shift sprints; Alt dodges; left/right
mouse perform light/heavy attacks; Q locks on; mouse wheel changes targets;
E interacts/advances dialogue; I opens inventory; J opens the journal; H drinks
a tonic; Escape pauses or goes back. Repeated light presses near recovery queue
a combo. Drinking takes 0.85 seconds and damage interrupts it without spending
the item. Saved custom bindings take priority over these defaults.

Settings includes all 17 remappable actions, conflict handling, sensitivity,
camera distance/shake, graphics, audio, English/简体中文, and minimap size/rotation/
visibility. Escape always remains available to return from menus.

The journal tracks the main story and independently accepted side quests. Speak
to Mira, Tamsin, Bram and Nell for optional tasks. Complete The Broken Forge to
unlock Bram's actual weapon upgrades; equip the intended weapon in the inventory
before upgrading. The forge shows current/next damage and exact costs.

## Saves

Save while alive, grounded, away from enemies and finished with actions/dialogue.
Waystones heal, activate respawn and attempt autosave. New Game starts a fresh
session; the previous disk save remains until the next successful save.

Godot's user data folder holds `wayfarer-save.json`, its backup, preferences and
keybindings outside the project. Schema V5 preserves quest, treasure, puzzle,
boss, equipment and upgrade state; V1–V4 migration is tested. Older late-story
saves retain their legacy route instead of being forced to replay added quests.
Begin a new adventure to experience the full new sequence. Tests use isolated
`user://test_runs` paths and do not replace normal progress.

## Verification and evidence

Run `tools/verify.ps1 -GodotPath <Godot-console-executable>` in PowerShell.
The latest full source run passed 1,232 assertions, both main-only and all-content
gameplay-input routes, and import/menu/game/Exit smoke checks. Native Forward+
and Compatibility full-content routes also passed. See [TEST_RESULTS.md](TEST_RESULTS.md),
[QUEST_VALIDATION.md](QUEST_VALIDATION.md) and [DELIVERY_REPORT.md](DELIVERY_REPORT.md).

Actual screenshots are indexed in [evidence/README.md](evidence/README.md).
These are source renders; they are not proof of a tested Windows release.
The automated routes use actual movement, combat and interactions, with scripted
steering and known solutions. The 30–45-minute first-time duration and 3–5-minute
puzzle target remain unverified; no human playtest or broad hardware performance
certification is claimed. Do not infer duration from quest counts.

## Source package and licenses

`python tools/package_source.py --git <git-executable>` creates a source ZIP from
the committed HEAD plus a snapshot manifest and adjacent SHA-256 checksum.
It excludes untracked files and ignored caches, saves, logs and executable builds.
Python is needed only for packaging or optional audio regeneration, not gameplay.

See [assets/LICENSES.md](assets/LICENSES.md) for original work, CC0 model provenance,
the bundled Noto Sans SC OFL font and Godot notices. The original synthesized
audio comprises six music tracks and forty effects, listed in AUDIO_ASSETS.md.
No later milestone has been started.
