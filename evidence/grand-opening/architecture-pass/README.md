# Valedorn architectural checkpoint — 2026-10-13

The palace now has a long roofed nave, flanking wings, lancet/tracery windows,
flying buttresses, pinnacles and rear towers. The original rose-window facade,
ivory/slate/gold palette and collapse identity remain. The ruined version shares
the footprint but has a roofless shell, broken wall ends, missing bays and roof
ribs. Its rose window remains visible. Dimensions/placements are in
data/valedorn_architecture.json; geometry is original project work.

New roof sheets use a private two-sided slate shader; shared materials and the
gameplay world are unchanged. Palace visuals use eleven material draws after
batching, including the four roof sheets. The full landmark measures about
49.6 x 51.4 x 46.4 metres. This is geometry/draw structure, not a frame-rate claim.

Actual native source fixtures capture capital at 7s, bridge at 20s, ruins at 120s
and the live title. Matching -compatibility images use the fallback renderer.
The fixtures seek prepared shots and force viewport draws; they are not natural
full-watch duration or human emotional-response evidence.

[Previous capital](../capital.png) / [current capital](capital.png), and
[previous title](../title-pass/menu-en.png) / [current title](title.png).
The larger nave and transept now give the landmark volume rather than a simple
tower cluster. The reference board still has greater terrain, foliage and facade
variety; this does not claim equivalent production quality.

Focused native architecture checks pass 6/0 per renderer: landmark identity,
actual expanded bounds, bounded material draws, collapse/restoration and shared
title/wards. Focused opening regression passes 70/0. No timings, story cues,
audio stems, save schema, controls or gameplay colliders changed. Earlier full
regression/natural-watch/Windows evidence retains its named runtime scope.

The ArchitecturePass EXE independently renders the extended palace and new roof
shader in its live title. See windows-validation.txt and windows-title.png.
Full-watch/route/archive evidence still refers to its earlier named checkpoints. The goal is active: royal acting,
broader world-art/Chapter 1 overhaul and human acceptance remain unfinished.
