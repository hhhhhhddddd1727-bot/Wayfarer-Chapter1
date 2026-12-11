# Grand opening audio addition — 2026-10-13

Two original 180-second stereo WAVs (score and synchronized sound design) and
24 offline-rendered narration WAVs (12 original lines in EN/zh) supplement the
prior 46 assets. tools/generate_cinematic_audio.py provides deterministic
composition/synthesis; tools/generate_cinematic_voice.ps1 renders original text
using installed Windows speech voices. No external recordings or music samples
are used. Narration is synthesized, not a claim of human voice acting.
The stems contain exact PCM silence at 107.4–110.4 seconds after reverb. Native
mixer verification, rather than file existence, is required to establish playback.
Music routes to Music; sound design and speech route to SFX. The JSON cue manifest
explicitly identifies every voice; no resource directory enumeration is used.

---
# Audio assets — Milestone 5
## Sources, authorship and rights
All 46 WAV files were synthesized specifically for Wayfarer by Codex during this
project: original note sequences/instrument synthesis/noise-based foley in
`tools/generate_audio.py`. No third-party recordings, sample library, imported
composition or commercial-game sound was used. The authoring source and WAVs are
included. They are original project assets supplied for the user's game use,
modification and distribution; no external attribution/payment requirement applies.
They are not imported CC0 assets and no third-party CC0 claim is made.
The opening adds bell.wav: original decaying inharmonic sine partials, authored
source tools/generate_bell.py. It plays three times before the bells fall silent;
it uses the existing SFX bus and explicit exported effect manifest.
The forge adds forge.wav: two original anvil strikes with decaying inharmonic
partials and a short noise transient, authored in tools/generate_forge_audio.py.
It plays through an always-processing UI voice while the world is paused.

Optional regeneration needs Python and NumPy; neither is required by the shipped
game. NumPy generates arrays at build time and is not distributed in the executable.
Godot engine and embedded dependency notices remain in assets/GODOT-*.txt and
in the Windows package. There is no external audio-source URL to attribute.

## Encoding and playback
22,050 Hz, signed 16-bit WAV; music is stereo, effects mono. Godot imports with
its standard QOA compression. AudioDirector sets decoded-frame loop bounds,
preloads from data/audio_effects.json and six explicit track names, crossfades
two Music voices for 1.5 seconds, and caps one-shot SFX at 16 voices.
Victory is a short one-shot, not a looping exploration track. Wind/water loop
locally; other SFX are one-shots. Master, Music and SFX use the existing buses.

Grass/dirt/stone footsteps are routed in this map. step_wood.wav is available but
unused because this chapter has no surfaced wooden walk area. footstep.wav is
the retained fallback. Audio quality is simple synthesized instrumentation/foley;
native nonzero PCM testing proves playback, not a human quality endorsement.

## Complete file inventory
Every file below is under assets/audio/ and has the same original-project provenance.

| File | Duration | Channels | Use |
| --- | --- | --- | --- |
| bell.wav | 2.60 s | 1 | Opening bells before the silence |
| bird.wav | 1.70 s | 1 | SFX / ambience |
| boss.wav | 36.92 s | 2 | Guardian • 104 BPM |
| boss_slam.wav | 0.32 s | 1 | SFX / ambience |
| boss_sweep.wav | 0.32 s | 1 | SFX / ambience |
| boss_thrust.wav | 0.32 s | 1 | SFX / ambience |
| checkpoint.wav | 0.80 s | 1 | SFX / ambience |
| combat.wav | 32.00 s | 2 | Combat • 120 BPM |
| death.wav | 0.32 s | 1 | SFX / ambience |
| dodge.wav | 0.32 s | 1 | SFX / ambience |
| door.wav | 0.32 s | 1 | SFX / ambience |
| enemy_alert.wav | 0.32 s | 1 | SFX / ambience |
| enemy_heavy.wav | 0.32 s | 1 | SFX / ambience |
| enemy_ready.wav | 0.32 s | 1 | SFX / ambience |
| enemy_swing.wav | 0.32 s | 1 | SFX / ambience |
| exhausted.wav | 0.32 s | 1 | SFX / ambience |
| footstep.wav | 0.12 s | 1 | SFX / ambience |
| forge.wav | 0.75 s | 1 | Two anvil strikes / upgrade feedback |
| heal.wav | 0.80 s | 1 | SFX / ambience |
| heavy.wav | 0.32 s | 1 | SFX / ambience |
| hit.wav | 0.32 s | 1 | SFX / ambience |
| hurt.wav | 0.32 s | 1 | SFX / ambience |
| impact.wav | 0.32 s | 1 | SFX / ambience |
| inventory.wav | 0.32 s | 1 | SFX / ambience |
| jump.wav | 0.32 s | 1 | SFX / ambience |
| landing.wav | 0.32 s | 1 | SFX / ambience |
| menu.wav | 50.53 s | 2 | Main menu • 76 BPM |
| pickup.wav | 0.32 s | 1 | SFX / ambience |
| puzzle.wav | 0.32 s | 1 | SFX / ambience |
| quest_accept.wav | 0.32 s | 1 | SFX / ambience |
| quest_complete.wav | 0.80 s | 1 | SFX / ambience |
| stagger.wav | 0.32 s | 1 | SFX / ambience |
| step_dirt.wav | 0.12 s | 1 | SFX / ambience |
| step_grass.wav | 0.12 s | 1 | SFX / ambience |
| step_stone.wav | 0.12 s | 1 | SFX / ambience |
| step_wood.wav | 0.12 s | 1 | SFX / ambience |
| swing.wav | 0.32 s | 1 | SFX / ambience |
| treasure.wav | 0.80 s | 1 | SFX / ambience |
| ui_cancel.wav | 0.32 s | 1 | SFX / ambience |
| ui_confirm.wav | 0.32 s | 1 | SFX / ambience |
| ui_hover.wav | 0.32 s | 1 | SFX / ambience |
| victory.wav | 4.36 s | 2 | Victory • 110 BPM, one-shot |
| village.wav | 45.71 s | 2 | Village • 84 BPM |
| water.wav | 8.00 s | 1 | SFX / ambience |
| wilderness.wav | 53.33 s | 2 | Wilderness • 72 BPM |
| wind.wav | 8.00 s | 1 | SFX / ambience |
