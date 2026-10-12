# Cinematic audio provenance

opening-score.wav and opening-effects.wav are original Wayfarer compositions
and synthesized sound design, authored by project code in
../../../tools/generate_cinematic_audio.py. Deterministic note sequences,
additive oscillators, filtered noise, delays and envelopes use no samples or
third-party composition. These original project assets are supplied for the
user's game use, modification and redistribution; no external sample license.

The 24 voice files contain the project's original narrative text in English and
Simplified Chinese, rendered offline using Microsoft Zira Desktop and Microsoft
Huihui Desktop installed on the authoring Windows PC. The generation script is
../../../tools/generate_cinematic_voice.ps1. Only generated WAV output is
included; Windows, SAPI and voice models are not bundled or relicensed. These
are synthesized narration, including a softened remembered line, not recordings
of hired actors or a real person's cloned voice. No network speech service was
used. CC0 is not asserted for Microsoft's software or voices.

Data identities and cue timings are in ../../../data/opening.json. Decode/mix
at runtime through Godot's standard importer and user-controlled Music/SFX
buses. Both stems last 180.000 seconds; exact zero samples are authored from
107.4 through 110.4 after all reverberation processing. No audio loops.
