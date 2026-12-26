# ── app_shell_generate_min_text_size(<font files...>) ────────────────────────
#
# Emits ${CMAKE_BINARY_DIR}/generated/ui_min_text_size.gen.h and defines the
# target `generate_ui_min_text_size`. app_shell itself no longer includes the
# header: computeUiMetrics(shortSide, minReadablePx) takes the floor as a value.
# An app that wants the generated constant can include the header and pass its
# kMinReadableTextSizePx; add_dependencies(... generate_ui_min_text_size) only
# for that use, not for app_shell itself.
#
# The value it computes is the smallest device-pixel size at which the given
# faces can still be rendered legibly — derived from their own outline geometry
# by the min_text_size tool of test_VulkanFontEngine (tools/min_text_size; it is a host generator, not part of
# the essential font engine). That makes it a per-APPLICATION
# number, not a library constant: it depends on the fonts the app ships, and the
# emitted floor is the WORST case across them. List exactly the faces the app
# actually loads; one left out here could render below its own floor.
#
# Built through ExternalProject_Add rather than add_subdirectory because the
# tool independently builds FreeType, which collides by target name with the
# copy vk_canvas_text already builds for its text engine.
#
# NOT usable when cross-compiling: the tool has to RUN on the build machine.
# Android copies the header out of a desktop build tree instead — see
# android/CMakeLists.txt in any consumer that has an Android target.

include(ExternalProject)

# Where the tool lives: test_VulkanFontEngine/tools/min_text_size, the sibling of the font engine checkout.
# Override with -DFONT_ENGINE_TEST_DIR=<test_VulkanFontEngine checkout> (the old layout, where the tool sat inside
# the engine at ${FONT_ENGINE_DIR}/tools/min_text_size, is used as a fallback). The tool finds the engine itself
# (sibling src_VulkanFontEngine); FONT_ENGINE_DIR is passed down as VFE_SRC_DIR so a non-sibling engine works too.
# The tool builds FreeType from the test_VulkanFontEngine submodule third_party/freetype
# (git submodule update --init in that checkout).
set(FONT_ENGINE_TEST_DIR "" CACHE PATH
    "test_VulkanFontEngine checkout holding tools/min_text_size (default: sibling of FONT_ENGINE_DIR)")

function(app_shell_generate_min_text_size)
    set(_fonts ${ARGN})
    # Needs the font engine and test_VulkanFontEngine/tools/min_text_size; stop early, naming the variable.
    include(${CMAKE_CURRENT_FUNCTION_LIST_DIR}/../../cmake/VceFontEngine.cmake)
    vce_require_font_engine()
    if(FONT_ENGINE_TEST_DIR)
        set(_tool_dir "${FONT_ENGINE_TEST_DIR}/tools/min_text_size")
    else()
        # Candidates, first match wins: the sibling of the font engine checkout, the sibling of this repository
        # (when the font engine is the submodule bundled inside it), then the old layout (tool inside the engine).
        get_filename_component(_cand1 "${FONT_ENGINE_DIR}/../test_VulkanFontEngine/tools/min_text_size" ABSOLUTE)
        get_filename_component(_cand2 "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/../../../test_VulkanFontEngine/tools/min_text_size" ABSOLUTE)
        set(_tool_dir "${_cand1}")
        foreach(_c "${_cand1}" "${_cand2}" "${FONT_ENGINE_DIR}/tools/min_text_size")
            if(EXISTS "${_c}/CMakeLists.txt")
                set(_tool_dir "${_c}")
                break()
            endif()
        endforeach()
    endif()
    if(NOT EXISTS "${_tool_dir}/CMakeLists.txt")
        message(FATAL_ERROR
            "app_shell_generate_min_text_size: tools/min_text_size not found at '${_tool_dir}'.\n"
            "  Clone test_VulkanFontEngine next to src_VulkanFontEngine (git submodule update --init inside it\n"
            "  for FreeType) or pass -DFONT_ENGINE_TEST_DIR=<test_VulkanFontEngine checkout>.")
    endif()
    if(NOT _fonts)
        message(FATAL_ERROR "app_shell_generate_min_text_size() needs at least one font file")
    endif()

    set(_install_dir ${CMAKE_BINARY_DIR}/min-text-size-install)
    if(WIN32)
        set(_bin min_text_size.exe)
    else()
        set(_bin min_text_size)
    endif()

    ExternalProject_Add(min_text_size_ext
        # The tool is in test_VulkanFontEngine (see above); the engine it measures with is FONT_ENGINE_DIR
        # (cmake/VceFontEngine.cmake), its own repository, not a child of vk_canvas.
        SOURCE_DIR ${_tool_dir}
        CMAKE_ARGS
            -G${CMAKE_GENERATOR}
            -DCMAKE_BUILD_TYPE=Release
            -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
            -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}
            -DCMAKE_CXX_FLAGS=${CMAKE_CXX_FLAGS}
            -DCMAKE_C_FLAGS=${CMAKE_C_FLAGS}
            -DVFE_SRC_DIR=${FONT_ENGINE_DIR}
        INSTALL_COMMAND ${CMAKE_COMMAND} -E copy
            <BINARY_DIR>/${_bin} ${_install_dir}/${_bin}
        BUILD_BYPRODUCTS ${_install_dir}/${_bin})

    set(_header ${CMAKE_BINARY_DIR}/generated/ui_min_text_size.gen.h)
    add_custom_command(
        OUTPUT ${_header}
        COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}/generated
        COMMAND ${_install_dir}/${_bin} --emit-header ${_header} 0.5 512 ${_fonts}
        DEPENDS min_text_size_ext ${_fonts}
        COMMENT "Computing minimum readable UI text size from font geometry")
    add_custom_target(generate_ui_min_text_size DEPENDS ${_header})
endfunction()
