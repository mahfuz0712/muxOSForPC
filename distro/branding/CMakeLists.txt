# muxOS branding files. Debian diverts the originals in the muxos-branding package (see debian/).
install(FILES os-release   DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES issue        DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES lsb-release  DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES 10-muxos.cfg DESTINATION ${CMAKE_INSTALL_SYSCONFDIR}/default/grub.d)
