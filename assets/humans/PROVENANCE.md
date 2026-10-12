# Licensed human cast — 2026-10-13

Selected files from Quaternius's free Standard editions, downloaded through the
creator's official itch.io pages. All three included licenses identify CC0 1.0
Universal. No paid/Source edition files were acquired or redistributed.

| Pack | Official source | Download archive SHA-256 |
| --- | --- | --- |
| Universal Base Characters | https://quaternius.itch.io/universal-base-characters | fdbf1804c90dfc1ea03e992bff7da2dfd1a79318e13270a660180f9308455f40 |
| Modular Character Outfits — Fantasy | https://quaternius.itch.io/modular-character-outfits-fantasy | c3468b18871cc8c8f05ab14df7712baf22cb9f389cbd870babf130e595187f70 |
| Universal Animation Library | https://quaternius.itch.io/universal-animation-library | cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724 |

All archives passed their ZIP CRC checks. The Standard base pack contains two
Superhero body models, not all six advertised for the complete kit. The Standard
outfit pack contains male/female Peasant and Ranger outfits. This project uses
Peasant outfits for the royal/citizen cast; the Ranger is prepared for a future
traveler benchmark and is not yet the gameplay protagonist. The Standard
animation library provides 43 clips, not the complete library's 120+.

`tools/prepare_human_assets.py` reproducibly selects the source outfits and
bakes source head/neck triangles, eyes, eyebrows and hairstyle meshes into their
head-bone attachment coordinates. Faces have no facial animation rig. Existing
head geometry was adapted, not generated from the supplied concept board.
The script also resolves the upstream `_png.png` texture-name discrepancy.
Normal/UV attributes and original texture maps are retained. Runtime library
copies strip root displacement and align the pelvis rest offset to each outfit.
Private runtime fabric materials, pleated skirt mesh, crown, pendant gestures,
two-arm reach, head orientation and scene choreography are project adaptations.

See LICENSE-Base.txt, LICENSE-Outfits.txt and LICENSE-Animations.txt for the
unaltered vendor notices. No website scripts are included or executed.
