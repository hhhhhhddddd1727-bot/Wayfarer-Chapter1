# Shared traveler integration — current checkpoint, 2026-10-13

The cinematic and gameplay protagonist now share the licensed normal-proportion
Ranger rig, flame pendant, fitted original steel blade and skinned green cloak.
The film uses an undrawn weapon and casual walk; gameplay retains the existing
controller/visual API with directional locomotion, source sword/consume clips,
private animation libraries, stripped root motion and contact-clock hand poses.
Movement, combat costs/damage, controls and V5 save behavior are unchanged.

Full source verification passed 1,272 assertions and both main/all-content input
routes. Focused traveler checks pass 22/0 in each renderer; native combat controls
pass 19/0 each; native combat effects pass 80/0 each; cast regression passes 23/0.
Natural Forward+ opening playback passes 77/0, measures 180.686s including exit
fade, and has maximum audio/timeline drift 0.0232s. Available RTX 4070 Laptop GPU:
capped median/p95 frame waits 16.661/16.978ms. These are controlled QA results,
not first-time playtime, human combat feel or performance on other hardware.

Actual renders and detailed scope: evidence/grand-opening/traveler-pass/README.md.
The updated Windows build independently passes full watch into gameplay, Escape,
isolated save/Continue bypass, Chinese replay/menu return and new-game click-skip.
See evidence/grand-opening/traveler-pass/windows-validation.txt for scope and the exact executable hash.
Current source/Windows archives passed extraction, CRC and all 806 source / 16
Windows manifest hashes. Fresh extracted source passes import, opening 70/0,
traveler 22/0 and the complete all-content route (zero failures). Archives snapshot
037eb1b with runtime 2f1c3b0; subsequent records change documentation only.
See evidence/grand-opening/traveler-pass/package-validation.txt. Older packages
below retain their named runtime checkpoints.
The broader world/NPC/combat/powers/boss overhaul and human acceptance remain.
Compatibility full opening also passes 77/0: 180.674s including fade, maximum
audio/timeline drift 0.0236s; capped median/p95 frame waits 16.668/17.154ms.
Faces have no facial animation rig. The goal remains active.

---
Current cast checkpoint: [character pass](grand-opening/character-pass/README.md)
contains real farewell/rupture renders and precise current source QA scopes.
Older EXE/archive evidence retains the previous cast.

# Grand opening evidence — 2026-10-13

Current cinematic captures and before/after comparison are in grand-opening/.
Read grand-opening/VALIDATION.md for native duration/mixer/camera-path evidence,
independent Windows checks and limits. overview.png and overview-compatibility.png
show the 16 actual 3D scenes; camera-sweep-0/1 images show their path endpoints.
Some current composition images are prepared sweeps, not natural-watch timings.
Windows screenshots are GUI-driven EXE evidence and can include an external
Codex pet overlay. No reference-board pixels are shipped as game textures.

---
# Chapter 1 visual evidence

These are actual Godot source renders, captured and inspected during development.
Focused fixtures may prepare position/progression; the full-content route uses
ordinary movement, live combat, collected resources and interaction inputs.
Windows export testing was skipped by user request on 2026-10-12.

| Feature | Representative capture |
| --- | --- |
| Cinematic village and title | [Village](opening-peace-en.png), [Chinese title](opening-title-zh.png) |
| Three modeled enemies | [Forest creature](enemy-brambleling-idle.png), [corrupted humanoid](enemy-corrupted-idle.png), [sentinel](enemy-sentinel-idle.png) |
| Guardian | [Bellkeeper](enemy-warden-attack.png) |
| Light combo | [First](combat-free-light1-swing.png), [second](combat-free-light2-swing.png), [third](combat-free-light3-swing.png) |
| Heavy attack | [Impact](combat-free-heavy.png) |
| Shrine puzzle | [Forecourt](puzzle-forecourt-en.png), [success](puzzle-success-zh.png) |
| Chinese interface | [Settings](locale-zh_CN-settings.png), [inventory](satchel-all-zh.png) |
| River and accurate minimap | [Silverrun](map-river-en.png) |
| Inventory through full route | [Gathered items](route-repair-ordinary-satchel.png) |
| Earned +3 forge upgrade | [Forge](route-repair-ordinary-forge.png) |
| Reached tower/cave | [Tower](route-repair-watchtower-signal.png), [cave](route-repair-seal-cave.png) |
| Actual chapter ending | [Return to Fernhollow](route-repair-chapter-complete.png) |

Earlier milestone images remain as historical evidence. Static images establish
appearance, not duration, animation timing or gameplay reachability by themselves.
See TEST_RESULTS.md and QUEST_VALIDATION.md in the project root for those checks.
