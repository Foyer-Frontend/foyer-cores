# Fetches RetroAchievements/rcheevos and builds it as a static library.
# Used by the libretro player to track + report achievements.

include(FetchContent)

# Pinned to a tagged release rather than floating `develop` — upstream
# reorganized src/ on develop (src/rapi -> src/api, src/rcheevos ->
# src/runtime + src/client + src/util) and changed rc_client enum names,
# which broke every core build simultaneously. Bump intentionally when
# updating foyer's cheevos.cpp alongside.
FetchContent_Declare(rcheevos
    GIT_REPOSITORY https://github.com/RetroAchievements/rcheevos.git
    GIT_TAG        v12.5.0
    GIT_SHALLOW    TRUE)
FetchContent_MakeAvailable(rcheevos)

set(_RC_DIR ${rcheevos_SOURCE_DIR})

# fceumm and rcheevos both ship internal MD5 implementations with conflicting
# symbol names (md5_init/process/finish/append). Patch rcheevos to prefix its
# functions with rc_md5_ so the linker doesn't see duplicates. Idempotent —
# repeated runs are no-ops once symbols are already prefixed.
file(GLOB_RECURSE _RC_MD5_TARGETS
    ${_RC_DIR}/src/*.c
    ${_RC_DIR}/src/*.h
    ${_RC_DIR}/include/*.h)
foreach(_p ${_RC_MD5_TARGETS})
    file(READ ${_p} _txt)
    string(REGEX REPLACE "([^A-Za-z0-9_])md5_init([^A-Za-z0-9_])"
        "\\1rc_md5_init\\2" _txt "${_txt}")
    string(REGEX REPLACE "([^A-Za-z0-9_])md5_process([^A-Za-z0-9_])"
        "\\1rc_md5_process\\2" _txt "${_txt}")
    string(REGEX REPLACE "([^A-Za-z0-9_])md5_finish([^A-Za-z0-9_])"
        "\\1rc_md5_finish\\2" _txt "${_txt}")
    string(REGEX REPLACE "([^A-Za-z0-9_])md5_append([^A-Za-z0-9_])"
        "\\1rc_md5_append\\2" _txt "${_txt}")
    file(WRITE ${_p} "${_txt}")
endforeach()

# Source list mirrors upstream's Makefile + their stand-alone build.
file(GLOB _RC_SRC
    ${_RC_DIR}/src/*.c
    ${_RC_DIR}/src/rapi/*.c
    ${_RC_DIR}/src/rcheevos/*.c
    ${_RC_DIR}/src/rhash/*.c)

if (NOT _RC_SRC)
    message(FATAL_ERROR
        "rcheevos.cmake: no C sources found under ${_RC_DIR}/src — "
        "check GIT_TAG / upstream directory layout")
endif()

add_library(rcheevos STATIC ${_RC_SRC})

# rcheevos_headers — INTERFACE lib that exposes only the include paths +
# the public RC_CLIENT_SUPPORTS_HASH define. Cores that embed their own
# copy of rcheevos in their static .a (e.g. PPSSPP) link against this
# *instead of* `rcheevos` to avoid duplicate-symbol errors. The shared
# frontend code in shared/libretro/cheevos.cpp compiles against the same
# rc_client API either way.
add_library(rcheevos_headers INTERFACE)
target_include_directories(rcheevos_headers INTERFACE
    ${_RC_DIR}/include
    ${_RC_DIR}/src
    ${CMAKE_SOURCE_DIR}/shared/libretro)   # for libretro.h vendored in foyer
target_compile_definitions(rcheevos_headers INTERFACE
    RC_CLIENT_SUPPORTS_HASH=1)

target_link_libraries(rcheevos PUBLIC rcheevos_headers)

target_compile_options(rcheevos PRIVATE -w)
target_compile_definitions(rcheevos PRIVATE
    RC_DISABLE_LUA=1            # we don't use Lua-based test cases
    RC_NO_STD_THREAD=1)         # Switch threading goes through libnx

set_target_properties(rcheevos PROPERTIES
    C_STANDARD            99
    C_STANDARD_REQUIRED   ON
    POSITION_INDEPENDENT_CODE ON)
