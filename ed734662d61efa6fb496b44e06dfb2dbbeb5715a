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
# Human cinematic cast — current checkpoint, 2026-10-13

Licensed normal-proportion queen/child/king/scholar/citizen meshes replace the
same-Rogue stand-ins. Private animation/material adapters, head/hair attachments,
royal skirt/crown, upright hand/head choreography and closer farewell framing
are implemented. Opening passes 70/0 headless and 77/0 native Forward+; real
wall duration 180.670s, capped median/p95 16.665/16.933ms, maximum drift 0.0247s.
Focused drama passes 9/0 per renderer; human rig tests 23/0. Fresh asset-only
import is clean. Full verification scopes, real images and limits are in
[evidence/grand-opening/character-pass/README.md](character-pass/README.md).

These changes are cinematic-only. Gameplay protagonist/NPC art, facial refinement,
wider Chapter 1 overhaul and human acceptance remain. Current EXE/ZIP packages
still contain the preceding DramaPass cast; this new revision has no refreshed
Windows or archive verification. Full gameplay suites were not repeated, and
standalone checks do not silently change verify.ps1's total. The goal remains active.

---
# Cinematic verification record — 2026-10-13

## Latest rupture/farewell pass

Current source: branching energy and hall/capital blast fronts, deterministic
sparks/masonry, a clearer rupture camera, continuous queen placement, two-arm
contact and the pendant gesture. Full Forward+ watch 77/0, 180.682s including
exit fade, capped median/p95 16.663/16.937ms and maximum audio drift 0.0230s.
Headless opening 70/0 and separate native drama fixture 9/0 per renderer pass.
The focused fixture checks contact against the rendered torso/pendant, replay
stability, bounded resources, the cut and the saved zero-shake setting.

Current major Forward+ frames are natural playback. Current drama Compatibility
frames are prepared native renders; the previous complete Compatibility watch
belongs to the preceding art revision. The current EXE independently completed
New Game full watch into the starting HUD and responded to physical Escape.
Its embedded PCK hash is a9b61db4871adeef17846b2442a100f192f240bc02cff005e510f71d7fd7844a.
See drama-pass/README.md for scopes, actual frames and remaining art gaps. Audio
stems and gameplay systems are unchanged; broad suites were not repeated.

---

## Latest architectural art pass

This section supersedes the older runtime/art/package checkpoint below. Changes
are confined to cinematic architecture, surfaces, lighting and royal clothing.
Source atlas files, player/controller API, gameplay data, saves and audio stems
are unchanged. Before/after links are in art-pass/README.md; current individual
scene frames supersede the older montage sheets.

- Import/parser PASS, no error diagnostics; focused headless opening 70/0.
- Full unaccelerated Forward+ opening 77/0: 180.684s including exit fade,
  maximum mixer/timeline drift 0.0229s; capped median/p95 16.665/16.906ms.
- Full unaccelerated Compatibility opening 77/0: 180.690s including exit fade,
  maximum drift 0.0231s; capped median/p95 16.665/16.950ms.
- Both full watches capture every major shot, exercise EN/zh text, score/voice,
  exact native silence, held/click skip, replay return, Continue bypass and
  playable fresh-game state. They use --max-fps 60 and --quit-after 30000.
- Prepared camera sweeps cover 48 start/middle/end renders per renderer; 600
  animated evaluations have zero VillageGeo cached-material growth. These
  final sweeps cover the apse/shaft adjustment and garden crystal placement.
  The final garden radius moved from eight to seven metres to keep all crystals
  below the raised processional steps. Full natural watches preceded only this
  static placement correction; final sweeps directly inspect the changed shot.
  Current network.png/network-compatibility.png are final prepared midpoint
  renders after that correction; other major-shot images are natural playback.
- Development inspection caught an overbright Compatibility additive shaft.
  It was replaced with a bounded alpha blend; final renders show the corrected
  hall. Royal fabric keeps skin/leather detail rather than changing the atlas.

Hardware: Windows, i9-14900HX, RTX 4070 Laptop GPU; Vulkan 1.4.341 Forward+ and
OpenGL 3.3 NVIDIA 610.74 Compatibility. These capped QA frame measurements are
observations on this machine, not a cross-hardware performance certification.
The Compatibility run briefly overlapped export and independent EXE inspection.
The broad 1272 assertions and two gameplay routes below were not repeated for
unchanged gameplay. The eight earlier mixer checks remain evidence for unchanged
stems/bus configuration; current native watches recheck output and exact silence.

Updated Windows candidate: Wayfarer-GrandOpening-ArtPass.exe, embedded PCK,
Final SHA-256 25c35f100f4d6436c3d7bdfcfcad63e4f2e135995f6ede1ad9d9916840cf06c1.
It runs from a fresh temporary directory without the source or .godot cache.
The preceding ecd67a0 build's GUI New Game full watch reached the starting quest/HUD;
physical Escape opened pause. Its gallery click-skip returned to the actual menu.
Final candidate 25c35f1 differs only in the garden's static radius. Its independent
GUI full watch also reached the starting HUD and physical Escape opened pause;
see art-pass/exe-final-gameplay-after-watch.png and exe-final-pause.png.
Its New Game click-skip also reached the starting HUD; see
art-pass/exe-final-gameplay-after-skip.png. No test scene/script was loaded in
the executable and no release QA bootstrap was added.
Current exported screenshots are in art-pass/exe-*.png. The blue
floating desktop pet/cursor overlay belongs to Codex and is not shipped game UI.
The exported watch was observed through UI; exact duration above is measured
by native source instrumentation, not inferred from screenshot polling.

Source archive: Wayfarer-GrandOpening-ArtPass-Source.zip, runtime/art commit
3006d93c7de2a948b2b998d4899e54f0f9e6fa4a; SHA-256
fa57ec09b8f04d493912c06741cdca25070bce79a63f6a25e2f8021d1eb67a8f.
ZIP CRC, unique entries and all 640 manifest file hashes PASS. A fresh extraction
had no .godot/.git/test-artifacts; native headless import reported no errors and
its complete opening/watch/skip/replay/Continue fixture passed 70/0. The retained
full gameplay route was not repeated for these cinema-only changes. Later source
commits add validation wording/screenshots only; the archive's runtime is current.

Reference comparison still shows chibi figures, repeated silhouettes and a
rupture effect needing further polish. No facial lip sync or human emotional
acceptance is claimed. The full active reference/overhaul goal remains unfinished.

---

Runtime code checkpoint: f20b7ea (backgrounds/private material repair).
Earlier source recovery: 25192af; opening implementation: 707037e;
mixer clock: d1c3dfa; camera/capital repair: a2ab83a.

## Automated source

Full tools/verify.ps1 passed: 1,272 assertions, import/parser, menu/Game/Exit,
starting-sword main route and all-content route. Main route: failures=0,
341.6 simulated active seconds; all-content: failures=0, earned damage 30→41.
These routes use efficient scripted steering and known solutions. They are not
human duration estimates. After cinema-only follow-up repairs, focused opening
70 checks passed again; localization 20 and text presentation eight passed for
the new optional lore. No gameplay/controller/save behavior was changed after
the full regression run, beyond these displayed lore strings and cinema assets.

## Native watch, synchronization and sound

Godot 4.7.2 standard. Intel Core i9-14900HX; NVIDIA RTX 4070 Laptop GPU.
Native full watch uses a 60 FPS cap and real audio time, never --fixed-fps.

| Renderer | Measured cinematic wall duration including 0.65s exit fade | Median / p95 frame ms | Maximum measured score drift | Result |
|---|---:|---:|---:|---|
| Forward+ (final camera) | 180.686 s | 16.665 / 17.161 | 0.0242 s | 77 checks, zero failures |
| Compatibility (mixer clock) | 180.684 s | 16.664 / 17.146 | 0.0463 s | 77 checks, zero failures |

Game-scene construction occurs after this recorded movie duration. The first
measurement incorrectly included construction; the final timer records the
transition before changing scenes. Some rendering checks ran concurrently;
these are capped native observations, not an isolated hardware benchmark or
cross-PC performance claim. The final background/material-only changes were
then inspected with a 48-image camera sweep per renderer, spanning start,
middle and end of every shot. A 600-evaluation material stress check measured
zero growth in the shared cached-material table.

Eight native mixer checks passed. Before/after collapse sound is nonzero, silence
107.4–110.4 is zero RMS, Music/SFX mute gives zero RMS and unmuting Music restores
samples. Master preference sets the engine output-bus mute; an effect on Master
is upstream of its attenuation and cannot itself prove post-Master silence.
Isolated remembered voice reaches the mixer: EN RMS 0.017452858, zh RMS
0.008844609, with score muted and the sound-design stem stopped.

## Visual inspection

Both supplied images and prior actual project renders were read before editing.
Current overviews and 96 start/middle/end renders were inspected. The Heartfire
path was moved inside the hall after an EXE observation exposed an obstructing
banner. The capital now disappears fully and later scenery extends beyond the
frustum. Current image sources: natural native watch for unchanged shots;
prepared scene sweeps for the refreshed Heartfire/ruin/creature compositions.
The sweeps prove camera/set visibility and do not measure natural playback.

The concept board's sequence and motifs are recognizable: terraced kingdom and
causeway, golden Heartfire framed by cathedral ribs, crowned queen reaching to
her child, fractured magical light, lost capital, seasons/ruins, faded turquoise
stones, creatures and flame pendant. This is actual animated stylized 3D.
Its chibi rig proportions and mostly flat materials remain below the painted
board's detail. There is no facial lip sync; speech is synthesized. Human
emotional response and subjective score quality have not been tested.

## Independent Windows check

Windows PCK is embedded. The candidate runs from a temporary directory containing
only Wayfarer-GrandOpening.exe, with no source project or .godot cache. GUI-driven
checks observed New Game playback through the title into the real gameplay HUD,
Escape pause response, Chinese selection, natural Chinese gallery replay ending
at the menu, and click skip into a fresh playable scene. The source/script QA
entry point was never used inside the release executable. The final EXE after
background/material repair also completed the watch and returned to the actual
playable HUD. Its SHA-256 is
7a5ddefe434cdad0e8e90302562475fda30f97d1f10b41f145bbdca7af6633e8.
Movie duration is measured by the native source test; the GUI observer interval
is not reported as an exact EXE movie-duration measurement.
Full Windows chapter combat/progression is not certified by these opening tests.
Actual saves, bindings and preference bytes are compared/restored after GUI QA.
Desktop screenshots may include the user's floating Codex pet overlay; it is
not an asset or UI element in the game.

## Archive verification

Both ZIPs extracted successfully, passed CRC and every listed file SHA-256.
The initial source archive has 621 hashed files; the Windows archive has eleven
hashed files plus its release manifest. Fresh source extraction contained no
.godot or .git directory. Godot import passed with no parser/error diagnostics.
Its actual all-content input route passed: failures=0, 62.5 wall seconds / 548.5
simulated active seconds, damage 30→41, all quests/pickups/chests/NPCs/checkpoints,
forge and disk restore. This is efficient automation, not human playtime.

The final verified source archive adds this validation record and current report
wording; runtime scripts, scenes, assets, data and tests are compared against the
clean-tested archive. Windows binary SHA-256:
7a5ddefe434cdad0e8e90302562475fda30f97d1f10b41f145bbdca7af6633e8.
Windows ZIP SHA-256:
dedf9408e49a7696005277a4bab12691961578b10d606202523a966c6ada1e37.
Original preferences, bindings, save and backup save hashes all remained unchanged
following GUI QA. All acceptance windows/processes closed. No personal saves or
preferences are included in either archive.
