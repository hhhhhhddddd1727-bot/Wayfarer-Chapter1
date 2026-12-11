# Rupture and farewell — 2026-10-13

This pass replaces the rectangular energy slabs with twelve fixed branching
filaments, an expanding spherical blast front, 96 instanced sparks and 48 pieces
of masonry. Trajectories and shaders use the cinematic score clock, so seeking
does not create another burst. A second front crosses Valedorn as it disappears.
The rupture camera now pulls back along the hall instead of behind a pillar.
Its shake follows the existing saved shake preference, including zero.

The queen remains at the end of her interruption path when the rupture begins.
For the farewell she approaches the child, places the flame pendant, and reaches
both hands to the child's shoulders with a two-bone solve. The child carries the
same flame silhouette seen on the gameplay traveler and shrine. Neither the
child's fate nor the scholar's later identity is shown.

| Frame | Forward+ | Compatibility |
| --- | --- | --- |
| Farewell | [Render](farewell.png) | [Render](farewell-compatibility.png) |
| Rupture | [Render](rupture.png) | [Render](rupture-compatibility.png) |
| Capital wave | [Render](capital-wave.png) | [Render](capital-wave-compatibility.png) |

These are actual native prepared-timeline renders. The parent directory's current
Forward+ major-shot frames are from natural full playback. Older art-pass images
and montage sheets preserve the earlier checkpoint; they are not current shots.

Validation: full Forward+ natural playback 77/0, 180.682 seconds including exit
fade; median/p95 capped frame observations 16.663/16.937ms, maximum audio drift
0.0230s. Focused headless opening 70/0. The separate drama fixture verifies actual
hand contact, continuity across the cut, stable replays, bounded node/material
counts, concealed aftermath and zero shake. Both renderers pass all nine checks
and its renders were inspected. The source audio stems/bus layout are unchanged;
the current full watch rechecks exact silence and actual output. The full unchanged
gameplay suite is not repeated for this cinema-only pass.

Development inspection corrected a ribbon-construction parse error and an arm
rotation error: Godot bone poses are relative to their parent, not additive rest
rotations. Contact also uses the visible torso surface, rather than the chest
bone behind it. See the [Godot Skeleton3D API](https://docs.godotengine.org/en/stable/classes/class_skeleton3d.html).

Independent Windows candidate: Wayfarer-GrandOpening-DramaPass.exe, embedded PCK,
SHA256 a9b61db4871adeef17846b2442a100f192f240bc02cff005e510f71d7fd7844a.
It runs from a temporary directory without source/.godot. New Game full watch
returned to the actual starting HUD; physical Escape opened pause. A separate
New Game click-skip also reached the starting HUD. GUI screenshots
may include the external floating Codex pet/cursor overlay, which is not game UI.
The exact duration above is source instrumentation, not screenshot polling.
The initial import/export logs had only a benign warning that a nested extracted
QA project was ignored; no parser/export errors. Local QA now has .gdignore.

All geometry/shaders in this effect pass are original code. Imported rigs and
audio retain their existing documented licenses. Character proportions and facial
expression still fall short of the supplied board; no facial lip sync or human
emotional-response validation is claimed. The wider reference overhaul remains
unfinished, and the goal stays active.
