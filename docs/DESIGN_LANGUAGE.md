# MUX design language

* Background pure black `#000000`; accent neon cyan **`#00D9F5`** (the official emblem color); dim cyan for secondary text.
* Panels are *chamfered* rectangles (cut corners) with a thin cyan border and faint glow (`HudFrame`).
* Fonts: Orbitron for titles (optional), Roboto for UI, JetBrains Mono for code/numbers.
* Icons: single-stroke cyan SVGs in `desktop/lib/qml/icons`.
* Small displays: layouts must collapse (sidebars to icons, hidden labels); no fixed-size windows.
All values live in `desktop/lib/qml/Theme.qml`.
