# recipes/vba_next.cmake — libretro vba-next (fast GBA core).
#
# UNTESTED. First CI build will exercise it; the workflow's release job
# tolerates partial-matrix failures so a broken build here doesn't block
# the rest of the cores from publishing.

include(FetchContent)

FetchContent_Declare(libretro_vba_next
    GIT_REPOSITORY https://github.com/libretro/vba-next.git
    GIT_TAG        master
    GIT_SHALLOW    TRUE)
FetchContent_MakeAvailable(libretro_vba_next)

set(_VN ${libretro_vba_next_SOURCE_DIR})

set(_VN_COMMON ${_VN}/libretro-common)

# Upstream libretro/vba-next was a C++ codebase through ~2025; the
# 2026 cleanup renamed every src/*.cpp + libretro/libretro.cpp to
# plain .c (the code was already C-style — the rename matched
# reality). Recipe tracks the new layout.
set(_VN_ALL_SRC
    ${_VN}/src/gba.c
    ${_VN}/src/memory.c
    ${_VN}/src/sound.c
    ${_VN}/src/system.c
    ${_VN}/src/thread.c
    ${_VN}/libretro/libretro.c
    # libretro-common compat (filestream_* + friends — vba-next's
    # libretro.c calls these directly).
    ${_VN_COMMON}/compat/compat_posix_string.c
    ${_VN_COMMON}/compat/compat_strcasestr.c
    ${_VN_COMMON}/compat/compat_strl.c
    ${_VN_COMMON}/compat/fopen_utf8.c
    ${_VN_COMMON}/encodings/encoding_utf.c
    ${_VN_COMMON}/file/file_path.c
    ${_VN_COMMON}/file/file_path_io.c
    ${_VN_COMMON}/memalign.c
    ${_VN_COMMON}/streams/file_stream.c
    ${_VN_COMMON}/streams/file_stream_transforms.c
    ${_VN_COMMON}/string/stdstring.c
    ${_VN_COMMON}/time/rtime.c
    ${_VN_COMMON}/vfs/vfs_implementation.c
)
foyer_filter_existing_sources(_VN_FILTERED ${_VN_ALL_SRC})
add_library(core_vba_next STATIC ${_VN_FILTERED})
target_include_directories(core_vba_next PUBLIC
    ${_VN}/src
    ${_VN}/libretro
    ${_VN}/libretro-common/include
)
target_compile_definitions(core_vba_next PRIVATE
    __LIBRETRO__=1
    SWITCH=1
    __SWITCH__=1
    HAVE_LIBNX=1
    USE_FRAME_SKIP=1
    HAVE_HLE_BIOS=1
    FRONTEND_SUPPORTS_RGB565=1
    # vba-next's sources use `INLINE` as a return-type prefix on already
    # `static`-marked functions. Define it as just `inline` so we get
    # `inline static foo()` (legal) instead of `static inline static`
    # (duplicate 'static' error from libretro-common headers).
    INLINE=inline
)
target_compile_options(core_vba_next PRIVATE -w)
set_target_properties(core_vba_next PROPERTIES
    C_STANDARD                99
    C_STANDARD_REQUIRED       ON
    CXX_STANDARD              11
    CXX_STANDARD_REQUIRED     ON
    POSITION_INDEPENDENT_CODE ON)
