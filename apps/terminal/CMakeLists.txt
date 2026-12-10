find_package(PkgConfig REQUIRED)
pkg_check_modules(VTERM REQUIRED IMPORTED_TARGET vterm)

mux_add_app(mux-terminal
    URI MuxTerminal
    MAIN main.cpp
    SOURCES TerminalItem.h TerminalItem.cpp
    QML_FILES qml/Main.qml
    LIBS PkgConfig::VTERM util
    DESKTOP_FILE mux-terminal.desktop
)
