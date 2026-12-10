# Development

* Run nested: `scripts/dev-run-nested.sh` (a window on your current desktop; the same compositor code as the real session).
* Apps run standalone too: `build/apps/files/mux-files` (under any Wayland/X11 session).
* Add an app: create `apps/<name>/`, copy `apps/files/CMakeLists.txt`, call `mux_add_app(...)`, add it to `apps/CMakeLists.txt`.
* Add a widget: put the QML file in `desktop/lib/qml/` and list it in `desktop/lib/CMakeLists.txt`.
* Colors/fonts/sizes: only through `Theme` ([DESIGN_LANGUAGE.md](DESIGN_LANGUAGE.md)).
* Lint: `scripts/lint.sh`. Tests: `tests/`.
