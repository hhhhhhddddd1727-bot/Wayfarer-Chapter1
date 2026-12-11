# Traveler integration evidence — 2026-10-13

The opening and playable protagonist now use the same normal-proportion CC0
Ranger/head/hair, original green travel cloak and flame pendant. The cloak is
skinned to the existing chest/pelvis; the fitted blade follows the right-hand
bone and preserves the existing VFX blade endpoints. The film keeps its weapon
undrawn. Private animations strip root displacement and preserve the controller
API. Combat overlays align the hand and blade with the existing contact clock.
No movement speeds, damage/costs, save schema or quest rewards changed.

Compared with the reference board's green-cloaked traveler, the silhouette,
normal body proportions and pendant now agree across film and gameplay. Faces
remain stylized and have no facial-animation rig. The reference architecture
has more varied surfaces, foliage and dressing than the current procedural sets;
these renders do not establish equivalent production quality or human emotional
response. Royal characters use the preceding licensed human-cast implementation.

[Previous pendant shot](previous-pendant.png) and
[current pendant shot](opening-pendant.png) use the same authored camera and story
beat. The current frame replaces the oversized Rogue silhouette with the fitted
green Ranger while preserving the recognizable flame and exact remembered line.

## Actual source renders

- opening-traveler.png / opening-pendant.png: natural Forward+ full-watch frames.
- idle.png, move-0 through move-3.png, attack-0 through attack-3.png and heal.png:
  prepared native gameplay visual fixtures. Matching -compatibility images use
  Compatibility. Fixtures position the camera and freeze gameplay physics;
  they do not prove ordinary traversal or first-time timing.
- windows-*.png: independent exported-game screenshots through computer use,
  saved without image editing. A temporary external engine override isolates QA
  userdata; it is excluded from the release package and changes no scene/scripts.

## Verification scope

source-validation.txt preserves final lines from current source runs:

- 1,272 assertions across the full existing verify.ps1 suites, both complete
  starting-sword/main and all-content input routes, import/parser and smoke checks.
- 22 traveler checks per renderer: articulated rig, private required clips, root
  displacement removal, directional locomotion, attack timing/blade body contact
  and consume motion. These are bounded fixture assertions, not human feel.
- Native combat controls 19/0 per renderer and effects 80/0 per renderer.
- Cast regression 23/0.
- Opening 77/0 in each renderer. Natural Forward+: 180.686s including exit fade, maximum measured
  audio/timeline drift 0.0232s; full watch, complete native mixer silence, EN/zh,
  held/remapped skip, replay return, Continue bypass and valid gameplay transition.
- Natural Compatibility: 180.674s including fade, maximum audio/timeline drift
  0.0236s, capped median/p95 process-frame waits 16.668/17.154ms.
- On the available NVIDIA RTX 4070 Laptop GPU, capped median/p95 process-frame
  waits were 16.661/16.978ms. These are not a cross-hardware performance guarantee.

The all-content route's 548.5 simulated active seconds is scripted known-route
time, not first-time human duration. Wider NPC/world/combat/powers/boss overhaul,
human pacing, subjective audio/emotional response and other-PC performance remain.
Windows and package verification are recorded separately when actually completed.

## Windows integration

The updated embedded-PCK EXE independently completes a full watch into the actual
starting quest and responds to physical Escape. An isolated V5 save writes and
Continue loads it directly. Chinese menu/subtitles render in the exported game;
replay click-skip returns to the menu and new-game click-skip enters the Chinese
HUD. See windows-validation.txt for actions, exact EXE hash and duration limits.
The available release log is empty; source mixer/diagnostic evidence is explicitly
separate. Actual player settings, bindings, save and backup hashes are unchanged.

## Verified archives

Source and Windows ZIPs snapshot 037eb1b with runtime 2f1c3b0. Both pass
extraction, CRC and every manifest hash. The clean extracted source passes import,
70 opening checks, 22 traveler checks and the full all-content route with zero
failures. See package-validation.txt. Later records update documentation only;
no QA override, private profile, caches or test bootstrap is shipped.
