cmake_minimum_required(VERSION 3.10)
project(helloos-shell LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_AUTOMOC ON)

find_package(Qt5 REQUIRED COMPONENTS Core Gui Qml Quick)
find_package(ZLIB REQUIRED)

add_executable(helloos-shell
  main.cpp
  packagemanager.h packagemanager.cpp
  hardware.h hardware.cpp
  zipreader.h zipreader.cpp
  bootanimation.h bootanimation.cpp)

# Where the installed .pkg files live on the device
target_compile_definitions(helloos-shell PRIVATE
  HELLOOS_PKG_DIR="${CMAKE_INSTALL_PREFIX}/share/helloos/packages")
target_link_libraries(helloos-shell Qt5::Core Qt5::Gui Qt5::Qml Qt5::Quick ZLIB::ZLIB)

install(TARGETS helloos-shell RUNTIME DESTINATION bin)
