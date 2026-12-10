mux_add_app(mux-installer
    URI MuxInstaller
    MAIN main.cpp
    SOURCES InstallerBackend.h InstallerBackend.cpp
    QML_FILES ui/Main.qml
    DESKTOP_FILE data/mux-installer.desktop
)

install(PROGRAMS helper/mux-install-helper DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/org.muxos.installer.policy DESTINATION ${CMAKE_INSTALL_DATADIR}/polkit-1/actions)
