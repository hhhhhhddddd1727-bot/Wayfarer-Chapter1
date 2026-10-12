# KayKit player asset

Author: Kay Lousberg. Pack: KayKit Adventurers Character Pack 1.0.
Downloaded from the author's public repository on 2026-10-11:
https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0

Files originate in `addons/kaykit_character_pack_adventures/Characters/gltf/`:
Rogue.glb and rogue_texture.png. The GLB includes its texture, a 41-bone rig and
75 authored animation clips. LICENSE.txt is the unmodified upstream notice.
License: CC0 1.0, permitting reuse, modification and distribution.
https://creativecommons.org/publicdomain/zero/1.0/
Godot also extracts Rogue_rogue_texture.png from the GLB during import. It is an
identical copy of the supplied texture, covered by the same license.

SHA256 of downloaded files:
- Rogue.glb: e825437cd4d2ee9c1960b517a74a69101e33eb409ae7fa8cedc7134a998fbb7d
- rogue_texture.png: a4032e877c3b91939f5cdbb630349c1998fdbc3211bbd587c111125500fe4cc5
- LICENSE.txt: ae322141814056dda0deea7540d74c41d87aee1da319977cd1bd84ee5a923629

Runtime adaptation: scale 0.82, rotate to the controller's forward axis, hide unused
weapon attachments, duplicate imported animation libraries, remove root-bone
displacement and rotation tracks to keep physics authoritative. Movement clips
loop; action clips do not. Gameplay action time drives melee sampling. The
existing roll wrapper rotates the skinned model in the captured movement direction.
No network, Blender, plug-in or asset downloader is required to play.

Knight and Mage were evaluated but are not shipped or used. NPCs/enemies retain
their existing procedural visuals in this partial revision.
