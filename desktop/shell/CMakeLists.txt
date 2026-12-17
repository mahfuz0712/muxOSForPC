find_package(LayerShellQt REQUIRED)

# The visual components are shared with the legacy compositor shell (desktop/compositor/qml);
# they are compiled into this module under the same names.
set(_shared ../compositor/qml)
set(_shared_files Panel QuickSettingsPanel TaskTabs Dock DesktopIcons Launcher PowerMenu LockLayer)
set(_shared_qml)
foreach(_f ${_shared_files})
    set_source_files_properties(${_shared}/${_f}.qml PROPERTIES QT_RESOURCE_ALIAS ${_f}.qml)
    list(APPEND _shared_qml ${_shared}/${_f}.qml)
endforeach()

mux_add_app(mux-shell
    URI MuxShell
    MAIN main.cpp
    SOURCES MuxLayer.h MuxLayer.cpp WayfireIpc.h WayfireIpc.cpp
    QML_FILES
        qml/Main.qml
        ${_shared_qml}
    LIBS LayerShellQt::Interface
)
