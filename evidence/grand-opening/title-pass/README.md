# Title presentation checkpoint — 2026-10-13

The prototype village overview/slogan is replaced with a live Valedorn view,
warm atmospheric lighting, a recognizable palace/Waystones, moving citizens,
bounded camera drift and the same green-cloaked traveler overlooking the capital.
It uses the actual opening's city builder, with a city-only option that avoids
constructing the hall, aftermath and complete movie for the menu. No painted
reference pixels or external storyboard are used.

The left menu is narrower, with Wayfarer / The Last Light of Aetherfall branding,
New Game, optional Continue, Replay, Settings and Exit. Settings reuses the existing
settings/controls/rebinding UI before gameplay. Escape closes settings or walks
back through its controls pages; closing from a button detaches and queue-frees
the overlay. English/Chinese strings and the licensed bundled font are retained.

Actual source renders: menu-en.png, menu-zh.png, settings-en.png; matching
-compatibility images use the fallback renderer. The supplied board's title
reference has stronger environmental variation and surface detail; this change
improves composition/hierarchy but does not claim equivalent production quality.

Focused source results: title checks 21/0 headless and 21/0 per renderer;
localization 20/0; opening 70/0; actual Exit-button smoke passes. Native ordinary
combat/pause/settings/rebinding capture passes 19/0 per renderer. Prior 1,272/two-route and natural
180.686/180.674s opening results belong to the traveler runtime checkpoint;
unchanged complete gameplay/movie suites were not repeated for this menu change.

Settings/binding writes use isolated user://test_runs profiles. Actual player's
four save/settings/bindings hashes remain unchanged. The TitlePass EXE has been
exported and independently checked: title/Settings/Escape, full watch into the
starting HUD, Chinese title and replay returning to the redesigned menu.
See windows-validation.txt. Archives preserve the verified traveler checkpoint.
The goal remains active: architectural variety, expressive royal acting, the
wider Chapter 1 overhaul and human emotional/pacing acceptance remain.

Before/after: [previous title](../traveler-pass/windows-menu-zh.png) and [current title](windows-title-zh.png).
