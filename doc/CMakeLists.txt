# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

project("OpenMS_MetaProSIP_doc")

#------------------------------------------------------------------------------
# The documentation of MetaProSIP (doxygen): the main page (doc/doxygen/public) and the
# tool page (the @page block in src/topp/MetaProSIP.cpp), which includes the generated
# command line and INI documentation (TOPP_MetaProSIP.cli/.html). The output goes to
# <build>/doc/html-metaprosip, next to which the html/ of the OpenMS core documentation is
# published.
#------------------------------------------------------------------------------

## doxygen-style list (quoted paths) of a CMake list of directories
macro(make_doxygen_path doxygen_style_list_var doc_path_list_var)
  set(${doxygen_style_list_var} "")
  foreach(_doc_path ${${doc_path_list_var}})
    set(${doxygen_style_list_var} "\"${_doc_path}\" ${${doxygen_style_list_var}}")
  endforeach()
endmacro()

if(ENABLE_DOCS AND NOT Doxygen_FOUND)
  message(STATUS "Doxygen not found. Disabling all documentation targets!")
elseif(ENABLE_DOCS)
  message(STATUS "Documentation is built (-D ENABLE_DOCS=On).")

  ## doxygen links @ref TOPP_<tool> and the classes of the OpenMS core through the tag file of
  ## the core documentation (OpenMS.tag, installed into share/doc of an OpenMS installation).
  ## Without it these references stay plain text and doxygen warns about them.
  set(_core_tagfile "${OPENMS_DOC_DIR}/OpenMS.tag")
  if(OPENMS_PACKAGE_VERSION_FULLSTRING STREQUAL OPENMS_PACKAGE_VERSION)
    set(_core_doc_url "https://archive.openms.de/openms/Documentation/release/${OPENMS_PACKAGE_VERSION}/html")
  else()
    set(_core_doc_url "https://archive.openms.de/openms/Documentation/nightly/latest/html")
  endif()
  if(OPENMS_DOC_DIR AND EXISTS "${_core_tagfile}")
    set(_default_tagfile "${_core_tagfile}=${_core_doc_url}")
  else()
    set(_default_tagfile "")
  endif()
  set(OPENMS_DOXYGEN_TAGFILE "${_default_tagfile}" CACHE STRING
      "Doxygen tag file of the OpenMS core documentation, as <file>=<html location>, e.g. <OpenMS prefix>/share/doc/OpenMS.tag=${_core_doc_url}. Empty: no links into the core documentation.")
  if(OPENMS_DOXYGEN_TAGFILE)
    message(STATUS "  linking the OpenMS documentation through ${OPENMS_DOXYGEN_TAGFILE}")
  else()
    message(STATUS "  no tag file of the OpenMS documentation (OPENMS_DOXYGEN_TAGFILE): references to TOPP tools and core classes are not linked")
  endif()

  #------------------------------------------------------------------------------
  # ToolDocumenter: writes TOPP_<tool>.cli / .html of the tools of this repository to
  # doxygen/parameters/output (it runs the tools)
  #------------------------------------------------------------------------------
  add_executable(ToolDocumenter EXCLUDE_FROM_ALL doxygen/parameters/ToolDocumenter.cpp)
  set_target_properties(ToolDocumenter PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/doxygen/parameters")
  target_link_libraries(ToolDocumenter OpenMS::OpenMS_CLI)
  add_custom_target(doc_progs)
  add_dependencies(doc_progs ToolDocumenter ${TOPP_TOOLS})

  #------------------------------------------------------------------------------
  # Initialize variables needed for a proper doxygen configuration
  #------------------------------------------------------------------------------
  set(CF_OPENMS_BIN_PATH ${PROJECT_BINARY_DIR})
  set(CF_OPENMS_SRC_PATH ${OPENMS_HOST_DIRECTORY})
  set(CF_OPENMS_PACKAGE_VERSION ${OPENMS_PACKAGE_VERSION_FULLSTRING})
  set(CF_OPENMS_DOXYGEN_TAGFILE "${OPENMS_DOXYGEN_TAGFILE}")
  if(CF_OPENMS_DOXYGEN_TAGFILE)
    set(CF_OPENMS_DOXYGEN_TAGFILE "\"${CF_OPENMS_DOXYGEN_TAGFILE}\"")
  endif()

  ## the sources with documentation: the tools (their @page blocks)
  set(OPENMS_DOCUMENTATION_DIRECTORIES "${OPENMS_HOST_DIRECTORY}/src/topp")
  make_doxygen_path(CF_OPENMS_DOCUMENTATION_DIRECTORIES OPENMS_DOCUMENTATION_DIRECTORIES)
  make_doxygen_path(CF_OPENMS_DOCUMENTATION_STRIP_INCLUDES OPENMS_DOCUMENTATION_DIRECTORIES)
  make_doxygen_path(CF_STRIP_PATH OPENMS_DOCUMENTATION_DIRECTORIES)

  ## DOT (Graphviz) is not used (HAVE_DOT = NO); its path is only filled in when present, to
  ## avoid a warning about a missing dot tool.
  if (TARGET Doxygen::dot)
    get_target_property(CF_DOXYGEN_DOT_EXECUTABLE Doxygen::dot IMPORTED_LOCATION)
  else()
    set(CF_DOXYGEN_DOT_EXECUTABLE "")
  endif()

  configure_file(${PROJECT_SOURCE_DIR}/doxygen/Doxyfile.in ${PROJECT_BINARY_DIR}/doxygen/Doxyfile)

  #------------------------------------------------------------------------------
  # Run time environment of the documenter, as for the tests (src/tests/CMakeLists.txt):
  # the tools need the tool registry of this build, libOpenMS the share/OpenMS of the core
  # (OPENMS_DATA_PATH, its last resort, e.g. for a moved SDK), and on Windows the DLLs of
  # the OpenMS core must be found.
  #------------------------------------------------------------------------------
  set(_doc_path_dirs ${OPENMS_BIN_DIR} ${OPENMS_LIB_DIR})
  if(WIN32)
    string(REPLACE ";" "\;" _doc_path "${_doc_path_dirs};$ENV{PATH}")
  else()
    string(REPLACE ";" ":" _doc_path "${_doc_path_dirs}:$ENV{PATH}")
  endif()
  set(_doc_env ${CMAKE_COMMAND} -E env
               "PATH=${_doc_path}"
               "OPENMS_DATA_PATH=${OPENMS_DATA_DIR}")
  if(NOT EXISTS "${OPENMS_DATA_DIR}/TOOLS/MetaProSIP.tsv")
    list(APPEND _doc_env "OPENMS_TOOL_REGISTRY_PATH=${OPENMS_TOOL_REGISTRY_BUILD_DIR}")
  endif()

  # where the tools are (with multi-config generators, in a subdirectory per configuration)
  set(_tool_bin_dir "$<TARGET_FILE_DIR:MetaProSIP>")

  add_custom_target(doc_param_internal
                    COMMAND ${CMAKE_COMMAND} -E make_directory doxygen/parameters/output/
                    COMMAND ${CMAKE_COMMAND} -E echo "Writing the command line and INI documentation of the tools"
                    COMMAND ${CMAKE_COMMAND} -E chdir doxygen/parameters/ ${_doc_env} $<TARGET_FILE:ToolDocumenter> ${_tool_bin_dir}
                    WORKING_DIRECTORY ${PROJECT_BINARY_DIR}
                    COMMENT "Build the parameter documentation of MetaProSIP"
                    VERBATIM)
  add_dependencies(doc_param_internal doc_progs)

  #------------------------------------------------------------------------------
  # doxygen
  #------------------------------------------------------------------------------
  set(_DOC_HTML_CODE
    COMMAND ${CMAKE_COMMAND} -E remove_directory html-metaprosip
    COMMAND ${CMAKE_COMMAND} -E chdir ${PROJECT_BINARY_DIR} $<TARGET_FILE:Doxygen::doxygen> doxygen/Doxyfile
    COMMAND ${CMAKE_COMMAND} -E echo "The documentation has been created: ${PROJECT_BINARY_DIR}/html-metaprosip/index.html"
    COMMAND ${CMAKE_COMMAND} -E echo "Doxygen warnings are in ${PROJECT_BINARY_DIR}/doxygen/doxygen-error.log"
    WORKING_DIRECTORY ${PROJECT_BINARY_DIR}
    COMMENT "Build the doxygen documentation of MetaProSIP"
  )

  add_custom_target(doc ${_DOC_HTML_CODE} VERBATIM)
  add_dependencies(doc doc_param_internal)

  add_custom_target(doc_class_only
                    ${_DOC_HTML_CODE}
                    COMMAND ${CMAKE_COMMAND} -E echo "NOTE: the generated tool documentation was not updated (target 'doc' does that)."
                    VERBATIM)

  install(DIRECTORY ${PROJECT_BINARY_DIR}/html-metaprosip
    DESTINATION ${INSTALL_DOC_DIR}
    COMPONENT doc_metaprosip
    OPTIONAL
    FILE_PERMISSIONS      OWNER_WRITE OWNER_READ
                          GROUP_READ
                          WORLD_READ
    DIRECTORY_PERMISSIONS OWNER_EXECUTE OWNER_WRITE OWNER_READ
                          GROUP_EXECUTE GROUP_READ
                          WORLD_EXECUTE WORLD_READ
    REGEX "^\\..*" EXCLUDE ## Exclude hidden files (svn, git, DSStore)
    REGEX ".*\\/\\..*" EXCLUDE ## Exclude hidden files in subdirectories
    REGEX ".*\\.map\$" EXCLUDE ## Exclude temporary map files
    REGEX ".*\\.md5\$" EXCLUDE ## Exclude temporary md5 files
  )
else()
  message(STATUS "Documentation is not built (-D ENABLE_DOCS=Off).")
endif()
