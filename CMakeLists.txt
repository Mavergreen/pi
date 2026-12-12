cmake_minimum_required(VERSION 3.25)

file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/UPSTREAM_VERSION" PI_UPSTREAM LIMIT_COUNT 1)
set(PI_VERSION "${PI_UPSTREAM}")
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/VERSION")
  file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/VERSION" PI_VERSION LIMIT_COUNT 1)
endif()

project(Pi LANGUAGES C OBJC)

find_package(MavericksShipyard REQUIRED)
include(Mavericks)
include(MavericksMode)
mavericks_build_mode(MAVERICKS_MODE)
message(STATUS "Pi for Mavericks ${PI_VERSION}: build mode ${MAVERICKS_MODE}")

option(PI_BUILD_UPDATER "Build the Sparkle updater (needs pi in the installed shipyard's product registry)" OFF)

if(PI_BUILD_UPDATER)
  include(MavericksSparkle)
  mavericks_add_updater_app(
    PRODUCT pi
    PRODUCT_NAME "Mavericks Pi"
    ALLOW_GENERIC
    VERSION "${PI_VERSION}"
    CONFIRM_TITLE "Mavericks Pi updated"
    CONFIRM_BODY "The next pi you start uses the new launcher.")
endif()
