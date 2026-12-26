# Where the font engine lives, and whether this build uses it at all.
#
# vk_canvas does NOT contain the font engine. It is a separate repository,
# https://github.com/minervarr/src_VulkanFontEngine (a sibling of this one in the split layout), and a build
# that wants text wires it in through ONE variable:
#
#   FONT_ENGINE_DIR   the src_VulkanFontEngine checkout (the directory holding its root CMakeLists.txt and
#                     shaders_src/; the engine has no core/ folder any more). Default, first match wins:
#                       1. <this repo>/src_VulkanFontEngine   (a git submodule added by the consumer,
#                                                              named exactly like the repository)
#                       2. <this repo>/../src_VulkanFontEngine (the sibling checkout)
#   VCE_WITH_TEXT     ON (default): build vk_canvas_text and vk_canvas_ui, which
#                     need the engine. OFF: shapes only; the engine is never
#                     looked at, never configured and need not exist.
#
# One copy per checkout; vk_canvas never vendors a second one. The min-text-size generator that used to be
# inside the engine now lives in test_VulkanFontEngine/tools/min_text_size (see app_shell/cmake/
# AppShellMinTextSize.cmake and the variable FONT_ENGINE_TEST_DIR).

include_guard(GLOBAL)

option(VCE_WITH_TEXT
    "Build text (vk_canvas_text, vk_canvas_ui); needs the font engine at FONT_ENGINE_DIR" ON)

get_filename_component(_vce_repo_root "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
if(EXISTS "${_vce_repo_root}/src_VulkanFontEngine/CMakeLists.txt")
    set(_vce_default_font_engine "${_vce_repo_root}/src_VulkanFontEngine")
else()
    get_filename_component(_vce_default_font_engine
        "${_vce_repo_root}/../src_VulkanFontEngine" ABSOLUTE)
endif()
set(FONT_ENGINE_DIR "${_vce_default_font_engine}" CACHE PATH
    "src_VulkanFontEngine checkout; default: bundled submodule if present, else sibling of this repository")

# Call from anything that needs the engine. Stops with a message that names the
# variable and the clone URL; never called when VCE_WITH_TEXT is OFF.
function(vce_require_font_engine)
    if(NOT EXISTS "${FONT_ENGINE_DIR}/CMakeLists.txt")
        message(FATAL_ERROR
            "vk_canvas text needs the font engine, but FONT_ENGINE_DIR='${FONT_ENGINE_DIR}' "
            "has no CMakeLists.txt (a src_VulkanFontEngine checkout has it at its root).\n"
            "  Clone it:  git clone https://github.com/minervarr/src_VulkanFontEngine <dir>\n"
            "  then pass  -DFONT_ENGINE_DIR=<dir>  (or clone it beside src_VkCanvasLbLaw, the default),\n"
            "  or configure shapes-only with -DVCE_WITH_TEXT=OFF.\n"
            "  (An old checkout that still has core/CMakeLists.txt is not supported: update it.)")
    endif()
endfunction()
