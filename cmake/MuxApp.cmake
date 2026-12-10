# mux_add_app(<target>
#     URI <qml module uri>
#     MAIN <main.cpp>
#     [SOURCES ...] [QML_FILES ...] [RESOURCES ...] [LIBS ...]
#     [DESKTOP_FILE <file.desktop>])
#
# Creates a Qt Quick executable that links the shared "Mux" QML module
# (desktop/lib) and installs it into the binary directory.
function(mux_add_app target)
    cmake_parse_arguments(A "" "URI;MAIN;DESKTOP_FILE" "SOURCES;QML_FILES;RESOURCES;LIBS" ${ARGN})

    qt_add_executable(${target} ${A_MAIN} ${A_SOURCES})
    qt_add_qml_module(${target}
        URI ${A_URI}
        VERSION 1.0
        QML_FILES ${A_QML_FILES}
        RESOURCES ${A_RESOURCES}
    )
    target_link_libraries(${target} PRIVATE
        mux muxplugin
        Qt6::Quick Qt6::QuickControls2
        ${A_LIBS})
    install(TARGETS ${target} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
    if(A_DESKTOP_FILE)
        install(FILES ${A_DESKTOP_FILE} DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    endif()
endfunction()
