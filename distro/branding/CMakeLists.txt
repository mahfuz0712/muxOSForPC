# muxOS branding files. Debian diverts the originals in the muxos-branding package (see debian/).
install(FILES os-release   DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES issue        DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES lsb-release  DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding)
install(FILES 10-muxos.cfg DESTINATION ${CMAKE_INSTALL_SYSCONFDIR}/default/grub.d)

# Boot splash and bootloader themes
install(DIRECTORY plymouth/muxos DESTINATION ${CMAKE_INSTALL_DATADIR}/plymouth/themes)
install(DIRECTORY grub-theme/muxos DESTINATION ${CMAKE_INSTALL_DATADIR}/grub/themes)

# Emblem as the OS / distributor icon (hicolor), plus a pixmap fallback.
foreach(s 16 24 32 48 64 128 256 512)
    install(FILES ${CMAKE_SOURCE_DIR}/assets/branding/png/logo-transparent-${s}.png
            DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/${s}x${s}/apps RENAME muxos.png)
endforeach()
install(FILES ${CMAKE_SOURCE_DIR}/assets/branding/png/logo-transparent-128.png
        DESTINATION ${CMAKE_INSTALL_DATADIR}/pixmaps RENAME muxos.png)
install(FILES ${CMAKE_SOURCE_DIR}/assets/branding/png/logo-transparent-256.png
        DESTINATION ${CMAKE_INSTALL_DATADIR}/muxos-branding RENAME logo.png)
