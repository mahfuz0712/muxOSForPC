add_executable(mux-wf-ipc mux-wf-ipc.cpp)
install(TARGETS mux-wf-ipc RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(PROGRAMS mux-session mux-idle mux-wayfire-conf mux-lock mux-audio-init mux-diag mux-gtk-theme mux-apply-display DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES mux.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/wayland-sessions)
install(FILES pam.d/mux-lock DESTINATION ${CMAKE_INSTALL_SYSCONFDIR}/pam.d)
install(FILES mux.conf DESTINATION ${CMAKE_INSTALL_SYSCONFDIR}/mux)
install(FILES greetd-config.toml
        DESTINATION ${CMAKE_INSTALL_DOCDIR}/examples
        RENAME greetd-config.toml)
install(FILES wayfire.ini DESTINATION ${CMAKE_INSTALL_DATADIR}/mux)
