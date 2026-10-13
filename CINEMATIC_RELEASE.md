# Grand opening release — 2026-10-13

Latest architecture runtime: 446ac0c, builds/Wayfarer-GrandOpening-ArchitecturePass.exe.
Valedorn's palace now has a long nave, side wings, tracery/buttresses and rear
towers; the ruins retain its rose window in a broken, roofless shell. Focused
native architecture checks pass 6/0 per renderer and opening regression 70/0.
The EXE independently renders the expanded palace and private roof shader on
the live title. This resource/visual smoke does not replace earlier full-watch,
audio, route or archive validation. See evidence/grand-opening/architecture-pass.

Latest menu runtime: ada2f02, builds/Wayfarer-GrandOpening-TitlePass.exe. It replaces
the prototype menu with live Valedorn / traveler composition and exposes settings
before gameplay. Source title checks pass 21/0 per renderer, localization 20/0,
opening 70/0, Exit smoke and native combat/pause 19/0 per renderer. Independent
Windows title/Settings/Escape and full watch into the starting quest pass.
The prior traveler ZIPs below remain the verified archive checkpoints. No new
archive claim is made for this menu revision. See evidence/grand-opening/title-pass.
The grand-opening goal remains active; richer architecture and expressive royal
acting still need work.

Current traveler checkpoint: Wayfarer-GrandOpening-Traveler.exe. Gameplay and
cinema share the normal-proportion Ranger, green skinned cloak and flame pendant.
The licensed royal cast, 180-second story, branching rupture and audio remain.
The source passes 1,272 assertions, both main/all-content routes, native traveler
22/0 and combat controls 19/0 per renderer. Natural Forward+ opening passes 77/0,
180.686s including fade. Independent updated EXE full watch reaches the actual
starting HUD; Escape opens pause and an isolated QA save is written successfully.
Windows replay/skip/language checks pass; Compatibility source full opening passes
77/0 at 180.674s. Both archives pass CRC/all hashes; fresh source import, opening
70/0, traveler 22/0 and the all-content route also pass. Archives snapshot 037eb1b
(runtime 2f1c3b0); later validation commits change documentation only. Current
packages: builds/Wayfarer-GrandOpening-Traveler-Source.zip and
builds/Wayfarer-GrandOpening-Traveler-Windows.zip. Previous
packages below belong to their named checkpoints. The broader overhaul remains
active, and human emotional response/pacing are not inferred from QA results.
See evidence/grand-opening/traveler-pass/README.md for actual images and scope.

Latest drama checkpoint: Wayfarer-GrandOpening-DramaPass.exe. It adds branching
rupture energy, hall/capital blast fronts, deterministic debris/sparks, a clearer
camera and a two-arm farewell/pendant gesture. The source measures 180.682s;
headless opening 70/0, native Forward+ opening 77/0 and focused Compatibility
drama 9/0 pass. Independent updated-EXE full watch reached gameplay and physical
Escape opened pause. See evidence/grand-opening/drama-pass/README.md. This remains
a partial art delivery: character proportions/faces and the wider overhaul are
unfinished. The ArtPass ZIP names below preserve the preceding checkpoint.
Current checkpoint archives: builds/Wayfarer-GrandOpening-DramaPass-Windows.zip
and builds/Wayfarer-GrandOpening-DramaPass-Source.zip. Both are extracted/hash
verified; clean extracted source passes import and 70 opening/nine drama checks.
Archive runtime commit is 8cc4231; later validation wording does not change it.

Wayfarer's existing Chapter 1 now opens with The Last Light of Aetherfall: an
approximately three-minute real-time animated 3D introduction. Valedorn's gold
and ivory skyline, its Waystone network and suspended Heartfire lead into royal
research, a dangerous ritual, a queen's farewell, magical rupture and complete
silence. Passing seasons lead to forgotten ruins, fading memories, creatures
and the existing traveler arriving at Fernhollow. Their pendant answers the
remembered line: "When the last light fades, follow the road home."

The opening keeps the central identities secret. Esme, Bram and Nell now have
short optional lore connecting the pendant, Windheart ember and Waystones to
what was seen. Existing chapter progression, saves, combat, controls, inventory
and forge remain; no new save schema or later chapter is introduced.

## Run

Extract the Windows ZIP into a writable folder and run
Wayfarer-GrandOpening-ArtPass.exe. The PCK is embedded; Godot and a source checkout are
not required. Run-Compatibility.cmd selects the OpenGL fallback. Start a new
adventure to watch the opening. Continue bypasses it. Hold your remapped
Interact key or Escape, or click Skip cinematic. Replay opening cinematic on
the main menu returns to that menu. Choose English or Simplified Chinese before
starting; narration and subtitles follow it. Pause → Settings controls volume.

The source ZIP contains project.godot, runtime assets, licenses, scripts, tests,
authoring tools, design notes and actual render evidence. Import it in Godot
4.7.2 standard/GDScript, wait for import, then press F5. A licensed Windows
installation and NumPy are needed only to regenerate the optional audio, not to
play. Source and Windows ZIPs include hash manifests and adjacent checksums.
Current art-pass packages: builds/Wayfarer-GrandOpening-ArtPass-Windows.zip and
builds/Wayfarer-GrandOpening-ArtPass-Source.zip. Their validation is recorded in
evidence/grand-opening/VALIDATION.md. The earlier Windows/source archives remain
preserved as historical checkpoints; the earlier clean-source all-content route
does not constitute a new full route test of this cinema-only revision.

## Verification

The source regression passed 1,272 assertions and both retained gameplay input
routes. Final cinematic checks exercise all 16 shots, full watch, held skip,
click skip, replay, Continue bypass, EN/zh cues, and matching fresh-game state.
Native mixer tests verify before/after sound, exact silence and Music/SFX mute;
Master mute is checked at the engine bus because the capture effect is upstream
of Master attenuation. Native full-watch runs use --max-fps 60, not --fixed-fps.
See evidence/grand-opening/VALIDATION.md for real duration, audio drift,
renderers, camera-path inspection, independent EXE evidence and package records.

## Art and production limits

This is deliberately stylized 3D using the existing CC0 KayKit traveler rig,
original architectural sets and royal costume attachments. It follows the
reference board's scene composition, gold/cyan light motifs, royal farewell and
ruin-to-traveler progression. The current art pass adds inhabited river wards,
gabled/dormer houses, facade details, ashlar/slate/trim materials, mountain ridges,
fluted columns, niches, colored glass and warm focal lights. Its low-poly models
and chibi proportions still do not
match the painted board's detailed, realistically proportioned character art.
Speech is offline synthesis rather than human voice acting; there is no facial
lip sync. Human emotional response and subjective score quality are unverified.
The wider gameplay/world overhaul in the background brief and the full planned
adventure are not delivered by this opening update. Chapter and puzzle first-time
human duration and performance on other PCs remain unverified. Windows checks
for this delivery establish the opening and its transitions, not a complete
Windows adventure playthrough. Startup can pause while procedural sets build.

Music/SFX and set/effect geometry are original project work. Character/creature
and font licenses are in licenses/; voice-output provenance accompanies them.
The external concept board's images are not shipped as game assets.
