# Icon theme "mux": freedesktop icon names mapped onto the HUD SVGs shipped in the Mux QML module.
set(_src ${CMAKE_SOURCE_DIR}/desktop/lib/qml/icons)
set(_dst ${CMAKE_INSTALL_DATADIR}/icons/mux/scalable)

install(FILES icons/mux/index.theme DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/mux)

# <freedesktop name>  <source svg>
set(_app_icons
    system-file-manager      folder
    utilities-terminal       terminal
    preferences-system       settings
    accessories-text-editor  document
    accessories-calculator   calculator
    system-software-install  cube
    web-browser              globe
    system-run               play
    applications-other       apps
    org.muxos.installer      cube
)
list(LENGTH _app_icons _n)
math(EXPR _last "${_n} - 1")
foreach(i RANGE 0 ${_last} 2)
    math(EXPR j "${i} + 1")
    list(GET _app_icons ${i} _name)
    list(GET _app_icons ${j} _svg)
    install(FILES ${_src}/${_svg}.svg DESTINATION ${_dst}/apps RENAME ${_name}.svg)
endforeach()

install(FILES ${_src}/folder.svg DESTINATION ${_dst}/places RENAME folder.svg)
install(FILES ${_src}/home.svg   DESTINATION ${_dst}/places RENAME user-home.svg)
install(FILES ${_src}/trash.svg  DESTINATION ${_dst}/places RENAME user-trash.svg)

# Wallpapers: only the optimized 1920x1080 files in assets/wallpapers (not originals/).
file(GLOB MUX_WALLPAPERS CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/wallpapers/*.png)
install(FILES ${MUX_WALLPAPERS} DESTINATION ${CMAKE_INSTALL_DATADIR}/mux/wallpapers)
