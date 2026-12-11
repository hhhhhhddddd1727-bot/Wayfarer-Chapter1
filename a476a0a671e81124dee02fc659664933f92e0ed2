# Licensed human cast — 2026-10-13

Selected files from Quaternius's free Standard editions, downloaded through the
creator's official itch.io pages. All four included licenses identify CC0 1.0
Universal. No paid/Source edition files were acquired or redistributed.

| Pack | Official source | Download archive SHA-256 |
| --- | --- | --- |
| Universal Base Characters | https://quaternius.itch.io/universal-base-characters | fdbf1804c90dfc1ea03e992bff7da2dfd1a79318e13270a660180f9308455f40 |
| Modular Character Outfits — Fantasy | https://quaternius.itch.io/modular-character-outfits-fantasy | c3468b18871cc8c8f05ab14df7712baf22cb9f389cbd870babf130e595187f70 |
| Universal Animation Library | https://quaternius.itch.io/universal-animation-library | cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724 |

All archives passed their ZIP CRC checks. The Standard base pack contains two
Superhero body models, not all six advertised for the complete kit. The Standard
outfit pack contains male/female Peasant and Ranger outfits. This project uses
Peasant outfits for the royal/citizen cast; the Ranger now supplies the traveler in both gameplay and the opening. The Standard
animation library provides 43 clips, not the complete library's 120+.

`tools/prepare_human_assets.py` reproducibly selects the source outfits and
bakes source head/neck triangles, eyes, eyebrows and hairstyle meshes into their
head-bone attachment coordinates. Imported faces have no facial animation rig. Existing
head geometry was adapted, not generated from the supplied concept board.
The script also resolves the upstream `_png.png` texture-name discrepancy.
Normal/UV attributes and original texture maps are retained. Runtime library
copies strip root displacement and align the pelvis rest offset to each outfit.
Private runtime fabric materials, pleated skirt mesh, crown, pendant gestures,
two-arm reach, head orientation and scene choreography are project adaptations.

See LICENSE-Base.txt, LICENSE-Outfits.txt and LICENSE-Animations.txt for the
unaltered vendor notices. No website scripts are included or executed.


Traveler integration — 2026-10-13: the gameplay and cinematic traveler now use
Male_Ranger, Male_Head and Hair_SimpleParted. The gameplay model retains the
controller/visual API and damage/stamina/save systems. The film traveler enters
with an undrawn weapon and the casual walk/idle library. Original private
steel-blade and skinned travel-cloak geometry replace the oversized starter
prop and add the green-cloak silhouette. The flame geometry is unchanged;
its scale is fitted to the new body's chest.

Universal Animation Library 2 Standard adds Consume and the regular/heavy sword
clips, from https://quaternius.itch.io/universal-animation-library-2.
Its creator page credits Quaternius and thanks animator Gonzalo Furnier.
Archive SHA-256: 4008ea208a604773a2b2177d965f0f5d3195498b5bf838c3f5785d68e95f2a68.
The 18,735,003-byte ZIP passed CRC; only UAL2_Standard.glb and its original
CC0 notice (LICENSE-Actions.txt) are included, not the RM/paid editions.

DirectionalLocomotion.tres is reproducible with
`tools/retarget_traveler_locomotion.gd`: backward motion is adapted from the
existing CC0 KayKit Rogue; side locomotion uses the CC0 Quaternius Jog_Fwd
with anatomical limb-direction retargeting and a controlled hip/torso turn.
Forward locomotion uses Jog_Fwd, sprint uses Sprint, and the film uses Walk.
Reference gait speeds were measured from foot excursion and clip duration;
these are animation calibration values, not changes to movement speed.

Regular A/B strike and recovery clips are joined; the first part of the heavy
combo is selected. Source root tracks remain removed. Runtime source clips
provide body/leg motion while data-driven spine, weapon-hand reach and blade
orientation match the existing gameplay startup/active/recovery clock. Finger
curl holds the new hilt. An explicit rest-pose reset prevents unanimated bones
from retaining a prior locomotion twist. These are authored runtime adaptations;
they are not claims of untouched mocap, facial animation or human combat feel.

Farewell acting adaptation — 2026-10-13: only the queen and child now receive
private runtime ArrayMeshes with three original bounded facial channels: blink,
concern and softening. Source head files, UVs/material identities and the outfit
skeletons are unchanged. Full target positions/normals/tangents preserve shading;
targets remain within 3cm of base head geometry. Reciprocal hand contact, gentle
torso lean, pendant gaze and finger relaxation are authored bone choreography.
These are limited facial/body adaptations, not a complete facial rig or lip-sync.
