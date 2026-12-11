find_package(Qt6 REQUIRED COMPONENTS WaylandCompositor)

mux_add_app(muxwm
    URI MuxWM
    MAIN main.cpp
    QML_FILES
        qml/Main.qml
        qml/MuxShell.qml
        qml/Panel.qml
        qml/QuickSettingsPanel.qml
        qml/TaskTabs.qml
        qml/Dock.qml
        qml/DesktopIcons.qml
        qml/Launcher.qml
        qml/PowerMenu.qml
        qml/WindowFrame.qml
        qml/LockLayer.qml
    LIBS Qt6::WaylandCompositor
)
