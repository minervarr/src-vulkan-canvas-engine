# ── app_shell ────────────────────────────────────────────────────────────────
#
# The application shell: the Host/AppView seam and the small pure-logic modules every app built on it
# needs (where files live, one type scale, which way round the window is).
#
#   app_shell            portable, links NOTHING. Pure logic plus headers.
#
# The per-platform Host implementations (app_shell_wayland, app_shell_win32, app_shell_android) are glue,
# NOT part of this repository: recipes in doc_VkCanvasLbLaw/recipes, working copies in
# test_VkCanvasLbLaw/glue/<platform> and in each application's platform repository. A consumer links
# `app_shell` plus exactly one of them. The tests (test_VkCanvasLbLaw) compile the pure sources directly,
# which is the property that keeps them honest.

cmake_minimum_required(VERSION 3.22)

set(APP_SHELL_DIR ${CMAKE_CURRENT_SOURCE_DIR} CACHE INTERNAL "app_shell source root")
# Default to the enclosing src_VkCanvasLbLaw checkout. A consumer may still override this before add_subdirectory().
set(VK_CANVAS_DIR ${CMAKE_CURRENT_LIST_DIR}/.. CACHE PATH
    "src_VkCanvasLbLaw source root; app_shell needs its module headers")

# The min-text-size generator remains available for apps that want to measure
# their own fonts (cmake/AppShellMinTextSize.cmake), but app_shell itself no
# longer consumes its header: UiMetrics takes the floor as an argument.
list(APPEND CMAKE_MODULE_PATH ${CMAKE_CURRENT_SOURCE_DIR}/cmake)
set(CMAKE_MODULE_PATH ${CMAKE_MODULE_PATH} PARENT_SCOPE)

# ── The portable half ────────────────────────────────────────────────────────
#
# ui_metrics.cc is the only portable file that includes anything of vk_canvas's
# (layout/type_scale.hh, the base-layer type scale). It links no engine target
# and needs no build-generated header.
# app_paths.cc is the DESKTOP answer to exeDir()/stateDir(): probe the OS for
# where the binary is, and $HOME for where to write. Neither question means
# anything on Android, where both are handed to the app for free — so there the
# same two functions come from os/app_paths_android.cc instead (compiled into
# app_shell_android), and this file is left out entirely. Building both is a
# duplicate-symbol link error, which is exactly the right failure for two
# implementations of one seam.
set(APP_SHELL_SOURCES ui_metrics.cc ui_orientation.cc utf16_utf8.cc)
if(NOT ANDROID)
    list(APPEND APP_SHELL_SOURCES app_paths.cc)
endif()

add_library(app_shell STATIC ${APP_SHELL_SOURCES})

# app_shell links no engine target, so it carries the include paths itself: the
# five module directories (gpu/ holds platform.hh and the AssetReader seam,
# asset_io.hh). It needs nothing from any other repository.
target_include_directories(app_shell PUBLIC
    ${APP_SHELL_DIR}
    ${VK_CANVAS_DIR}/base
    ${VK_CANVAS_DIR}/color
    ${VK_CANVAS_DIR}/geom
    ${VK_CANVAS_DIR}/paint
    ${VK_CANVAS_DIR}/input
    ${VK_CANVAS_DIR}/layout
    ${VK_CANVAS_DIR}/draw
    ${VK_CANVAS_DIR}/gpu)

target_compile_features(app_shell PUBLIC cxx_std_17)

# ── The three things an application tells its shell ─────────────────────────
#
# All three are cache variables with working defaults, so app_shell configures
# and builds on its own; a consumer sets them BEFORE add_subdirectory().
#
#   APP_SHELL_STATE_HOME  — directory name under $HOME for what the app WRITES.
#                           Empty (default) means beside the executable, which
#                           keeps a build tree and a portable tarball one
#                           self-contained folder; a name is what a system
#                           package needs, since /opt is root-owned.
#   APP_SHELL_APP_NAME    — names the log file and the Android logcat tag.
#   APP_SHELL_WIN_CLASS   — the Win32 window class. Only has to be unique per
#                           process; it is a cache variable purely so an app
#                           that already shipped one keeps it.
set(APP_SHELL_STATE_HOME "" CACHE STRING
    "Directory name under $HOME for files the app writes. Empty = beside the executable.")
set(APP_SHELL_APP_NAME "app" CACHE STRING
    "Base name for the log file and the Android logcat tag.")
set(APP_SHELL_WIN_CLASS "AppShellMain" CACHE STRING
    "Win32 window class name for the main window.")
# The title the USER reads, and the Wayland app_id the compositor matches
# against a .desktop file. Separate from APP_SHELL_APP_NAME, which names a log
# file and a logcat tag and so wants to be a bare identifier: this one wants
# capitals and spaces. Both desktop hosts used to have "Matrix Player" written
# into them, which is one application's name inside the file that must know no
# application — and it meant a second consumer's window announced itself as the
# first one's.
set(APP_SHELL_WINDOW_TITLE "App" CACHE STRING
    "Window title shown to the user (and the Wayland app_id, lowercased by the app).")
set(APP_SHELL_APP_ID "app" CACHE STRING
    "Wayland app_id / desktop-file base name. Reverse-DNS or a plain slug.")

set(APP_SHELL_NAME_DEFS
    APP_SHELL_LOG_NAME="${APP_SHELL_APP_NAME}"
    APP_SHELL_LOG_NAME_W=L"${APP_SHELL_APP_NAME}"
    APP_SHELL_WINDOW_CLASS=L"${APP_SHELL_WIN_CLASS}"
    APP_SHELL_WINDOW_TITLE="${APP_SHELL_WINDOW_TITLE}"
    APP_SHELL_WINDOW_TITLE_W=L"${APP_SHELL_WINDOW_TITLE}"
    APP_SHELL_APP_ID="${APP_SHELL_APP_ID}")

target_compile_definitions(app_shell PUBLIC ${APP_SHELL_NAME_DEFS})
if(APP_SHELL_STATE_HOME)
    target_compile_definitions(app_shell PRIVATE
        APP_SHELL_STATE_HOME="${APP_SHELL_STATE_HOME}")
endif()

# The three Host implementations (Wayland, Win32, Android), the Android Java half and the idle sample are glue:
# see test_VkCanvasLbLaw/glue/{linux,windows,android} and doc_VkCanvasLbLaw/recipes. os/file_byte_reader.hh (the
# desktop AssetReader over the filesystem) stays here: it is portable (an #ifdef _WIN32 path conversion).
# The four CPU-only tests live in the sibling repository test_VkCanvasLbLaw (tests/app_shell).
