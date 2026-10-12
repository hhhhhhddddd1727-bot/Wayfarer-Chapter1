# Chapter 1 audit - 2026-10-11
Authoritative baseline: clean Git 66ee35a; checkpoint 99ba63c.
Previous development turn made progress (source changes, tests and commits),
but did not satisfy the expanded chapter. The full repair goal remains active.

Working baseline: camera-relative movement, captured-direction rolls, melee,
lock-on, checkpoints, menus/remapping, music/SFX, rigged KayKit player,
checksum saves and seven reachable sequential quests. Prior automated route
completed all seven; this does not establish normal 30-minute gameplay.

| Area | Defined | Placed / reachable | Defect or absence |
| --- | --- | --- | --- |
| Main quests | welcome, remedy, road, echoes, bells, guardian, homecoming | Three villagers, herbs, three enemies, camp/memorial, nearby seals and guardian courtyard | Only seven; no watchtower or forgotten-seal quest/content. Main objectives reuse a very compact map. |
| Side quests | None | None | QuestLog has one sequential active index only; independent acceptance/progress/rewards do not exist. |
| NPCs | Esme, Bram, Mira | All three outside their buildings; interact range and LOS check | No further NPCs; repeated multi-paragraph dialogue. |
| Enemies | Brambleling and Aural guardian | Three bramblelings; guardian spawns after gate puzzle | Procedural primitive models and simple bob poses; no three distinct regular types. |
| Player / assets | CC0 KayKit Rogue, 41-bone skeleton/75 clips | Existing player visual | Usable rig; retain controller API. Enemy/prop/NPC models remain original procedural geometry. |
| World / landmarks | Village, north forest road, camp, memorial, arch, shrine courtyard | Reachable; convex perimeter and backing terrain | No river, watchtower, cave or major new exploration region. Dialogue/location promises need matched landmarks. |
| Interactables | Four herbs, three waystones, ten chapter objects | Ten include three seals, two caches, two notes, inscription, heart and shortcut | Caches have rewards but no opening animation. Seal symbols/area/progress are poorly distinguished. |
| Inventory | Seven item definitions/count dictionary | I or the player's custom binding opens modal text | No icons/categories/selected item controls; sword auto-equips merely on possession. |
| Forge | Bram dialogue | Bram accessible | No upgrade interface, costs, weapon level or persistent upgrades. This is missing functionality, not hidden content. |
| VFX | Tip samples, generic flat arc and bounded sparks | Active attacks and hit feedback | Uses a hard-coded tip offset on the imported weapon; weak uniform arcs and timing require native inspection. |
| Audio | Six original tracks, 38 effects | Explicit manifest, spatial/2D voices, native mixer tested | Retain; add cinematic bell/transition cues and forge feedback from suitable existing/generated sounds. |
| Languages/navigation/intro | None | None | No locale resources, Chinese font, minimap or New Game cinematic. |

Save constraints: V3 records sequential indices/reward ledgers, three enemy IDs,
four herb IDs and two cache IDs. Validation hard-codes these sets. Inserting
main quests or extra actors without migration would invalidate existing saves.
Add explicit schema/content migration before changing progression; preserve
old earned rewards, inventory, checkpoint and chapter flags. Do not restart saves.

Priority/order: 60-second skippable bilingual in-game opening; nine main quests
and four independent optional quests with reachable content; licensed animated
enemies/boss; blade-aligned VFX; clear puzzle; complete bilingual UI; coordinate
minimap and real stream/landmarks; functional inventory and +0..+3 forge;
concise dialogue; normal-play verification/timing; exported Windows validation.

Final acceptance evidence must include actual gameplay/exports and visual
inspection. Tests and data counts alone do not complete a phase. Goal remains
active until all requirements in the current user brief are verified.
