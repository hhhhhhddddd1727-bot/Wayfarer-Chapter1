# Grand opening checkpoint — 2026-10-13

Current drama candidate: Wayfarer-GrandOpening-DramaPass.exe, with revised rupture
and farewell animation. Source 70 opening checks, native Forward+ 77 checks and
focused Compatibility drama 9 checks pass. The new EXE independently completed
full watch into the starting HUD. See evidence/grand-opening/drama-pass/README.md.
This checkpoint still does not certify the full reference art/gameplay overhaul.

Latest architectural source/checkpoint: Wayfarer-GrandOpening-ArtPass.exe and
the ArtPass Windows/source archives named in CINEMATIC_RELEASE.md. This adds
inhabited river wards, detailed gables/facades, private materials, mountain ridges
and more focused hall lighting. Focused 70 source / 77 native checks per renderer
pass. Current validation and before/after evidence supersede the prior checkpoint
below. The full reference goal remains active for character/rupture polish and
the wider Chapter 1 overhaul; this is a stable partial delivery.

A new 180-second real-time animated 3D opening is integrated into the existing
Chapter 1. Windows export was newly authorized; builds/Wayfarer-GrandOpening.exe
is the new candidate. The original Repair.exe and earlier handoff are preserved.
Source regression, native playback/skip/replay/return and mixer checks passed.
Independent executable full-watch/return passed; archive extraction/hashes and clean-source all-content validation passed. Current
scope, art limitations and evidence are in CINEMATIC_RELEASE.md and
evidence/grand-opening/VALIDATION.md. This checkpoint does not certify the larger
reference brief's full gameplay/world overhaul or first-time human pacing.

---
# Wayfarer Chapter 1 — source delivery
2026-10-12. Windows export, executable QA and Windows ZIP were skipped at the
user's explicit request. This report covers the playable Godot source.

## Implemented and inspected
- Original project retained: opening, nine main/four optional quests, ten NPCs,
  fourteen reward chests, five checkpoints and an ending.
- Modeled/animated player, three regular enemy types and Bellkeeper; synchronized
  three-light/heavy effects, damage, sound, hit feedback, dodge and lock-on.
- Expanded connected village/forest/river/tower/cave/shrine, discoverable clues,
  clearer tablet puzzle, short dialogue and optional lore.
- Real-coordinate minimap, English/Simplified Chinese, functional inventory,
  healing/equipment and Bram's +0..+3 forge.
- Save V5 and V1–V4 migration; existing movement, menus, settings and custom
  keybindings retained. Camera, navigation, placement and UI defects repaired.

## Tested
The final gameplay source at 4cbaecf passed 1,232 automated assertions, editor
import and menu/game/Exit checks. Main-only starting-sword and all-content routes
pass. Full-content native Forward+ and Compatibility routes also pass with live
AI, normal movement/interactions and actual UI acceptance; no teleport, item,
health or progression grants. Steering/target choice/solutions are scripted.
The earned upgrade increases a real light hit from 30 to 41 and survives loading.
Opening full watch and held skip, both-language interfaces, audio mixer output,
combat effects, map, inventory and forge have focused native evidence.
See QUEST_VALIDATION.md, TEST_RESULTS.md and evidence/README.md.

Source-package verification PASS: 496 file hashes and ZIP CRC checked, extracted
into a new folder without .godot cache, imported in Godot 4.7.2 with no parser or
runtime errors, then completed the all-content route with zero failures. It
retested nine main/four optional quests, 14 chests, ten NPCs, five waystones,
inventory actions, earned +3 upgrade (30→41 damage) and save restoration.
Measured package route: 56.5 accelerated wall seconds / 548.5 simulated active
seconds. QA snapshot: cac6dd5. Final snapshot changes only handoff documentation
and adds this validation record; runtime content remains identical.

## Duration and limitations
| Measurement | Result |
| --- | --- |
| Complete opening, native | 60.53 seconds |
| Held skip transition, native | 2.78 seconds |
| Starting-sword main route, headless | 341.6 simulated active seconds |
| All-content route, headless | 548.5 simulated active seconds / 56.7 accelerated wall seconds |
| All-content route, Forward+ | 546.7 simulated active seconds / 126.8 wall seconds |
| All-content route, Compatibility | 548.7 simulated active seconds / 159.0 wall seconds |

These are known-solution automated routes. They do not establish a first-time
human duration, natural discovery, puzzle difficulty, enjoyment or real-time FPS.
The 30–45-minute chapter and 3–5-minute puzzle targets remain unverified.
Human combat feel, first-time pacing and broad midrange hardware performance
remain acceptance work; no known game-breaking failure appeared in the completed
source suites. This is not a claim that the full original 2–3-hour game is done.

## Handoff
Import project.godot in Godot 4.7.2 standard and press F5; README.md has controls.
The source ZIP includes runtime assets/licenses, tests, documentation and evidence;
no Godot engine, generated import cache, local user saves or executables.
SOURCE_SNAPSHOT.json identifies the exact committed snapshot and every file hash.
The adjacent .zip.sha256 identifies the archive.

Recommended next step within this milestone: a timed first-time playtest from
Begin adventure, with pauses excluded, recording main/optional completion time,
puzzle confusion, failed interactions and machine/rendering settings. Tune real
encounters and discoveries from that evidence before claiming the duration
target or beginning a later milestone.
