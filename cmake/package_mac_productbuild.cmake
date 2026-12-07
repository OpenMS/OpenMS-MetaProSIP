# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

## The macOS installer of MetaProSIP (productbuild), adapted from the installer of
## OpenMS-TOPP-GUI. It installs into the folder of the OpenMS core package of the same
## version, /Applications/OpenMS-<full version>: MetaProSIP into its bin/ (next to the TOPP
## tools of the core; it loads the core's libraries from lib/), the tool registry into
## share/OpenMS/TOOLS, the license and the documentation into share/doc.
##
## For info about this CPack generator and its capabilities, see the CMake documentation
## For info about productbuild and the flat package format see https://matthew-brett.github.io/docosx/flat_packages.html

## The folder of the core package: its name is "OpenMS-", not "${CPACK_PACKAGE_NAME}-".
set(CPACK_PACKAGING_INSTALL_PREFIX "/Applications/OpenMS-${OPENMS_PACKAGE_VERSION_FULLSTRING}")

## The component packages are de.openms.metaprosip.<component>, distinct from the core's
## de.openms.<component> and the GUI's de.openms.gui.<component>.
set(CPACK_PRODUCTBUILD_IDENTIFIER "de.openms.metaprosip")
set(CPACK_PRODUCTBUILD_RESOURCES_DIR ${PROJECT_SOURCE_DIR}/cmake/MacOSX)
set(CPACK_PRODUCTBUILD_BACKGROUND openms_logo_corner_small.png)
set(CPACK_PRODUCTBUILD_BACKGROUND_ALIGNMENT "bottomleft")
set(CPACK_PRODUCTBUILD_BACKGROUND_SCALING "none")

## Only the system domain (/Applications of the chosen volume): MetaProSIP has to go where
## the core is, and the installation check of the Distribution file (below) can only look
## for it there; an installation into the user's home could end up next to no core at all.
set(CPACK_PRODUCTBUILD_DOMAINS TRUE)
set(CPACK_PRODUCTBUILD_DOMAINS_ANYWHERE TRUE)
set(CPACK_PRODUCTBUILD_DOMAINS_ROOT TRUE)
set(CPACK_PRODUCTBUILD_DOMAINS_USER FALSE)

## The Distribution file comes from cmake/Modules/CPack.distribution.dist.in: CPack looks for
## that template in CMAKE_MODULE_PATH before its own. Ours is CMake's plus a <volume-check>,
## whose script accepts a volume only if the core is installed there (lib/libOpenMS.dylib
## under the install prefix), and which holds the <allowed-os-versions>: the installer refuses
## a macOS older than the deployment target, which package builds set through
## MACOSX_DEPLOYMENT_TARGET. Only CPACK_* variables reach the template; CPack copies them into
## CPackConfig.cmake without escaping, so they contain no double quotes.
string(REGEX REPLACE "^/" "" _openms_core_library "${CPACK_PACKAGING_INSTALL_PREFIX}/${INSTALL_LIB_DIR}/libOpenMS.dylib")
## a JavaScript string literal in single quotes, in a CDATA section
string(REPLACE "\\" "\\\\" _openms_core_library "${_openms_core_library}")
string(REPLACE "'" "\\'" _openms_core_library "${_openms_core_library}")
string(REPLACE "]]>" "]]\\x3e" _openms_core_library "${_openms_core_library}")
set(CPACK_OPENMS_CORE_LIBRARY "${_openms_core_library}")
string(REGEX REPLACE "[^A-Za-z0-9._+~-]" "_" CPACK_OPENMS_VERSION "${OPENMS_PACKAGE_VERSION_FULLSTRING}")
if(CMAKE_OSX_DEPLOYMENT_TARGET)
  set(CPACK_OPENMS_ALLOWED_OS_VERSIONS
      "<allowed-os-versions><os-version min='${CMAKE_OSX_DEPLOYMENT_TARGET}'/></allowed-os-versions>")
else()
  set(CPACK_OPENMS_ALLOWED_OS_VERSIONS "")
  message(WARNING "CMAKE_OSX_DEPLOYMENT_TARGET is not set, so the installer will not check the macOS version. Set MACOSX_DEPLOYMENT_TARGET to the macOS the core package targets.")
endif()

if(NOT DEFINED CPACK_PRODUCTBUILD_IDENTITY_NAME)
  message(WARNING "CPACK_PRODUCTBUILD_IDENTITY_NAME not set. PKG will not be signed. Make sure to specify an identity with a Developer ID: Installer certificate (not Application certificate).")
endif()

set(MACOS_TARGET_ARCHS ${CMAKE_OSX_ARCHITECTURES})
if (NOT MACOS_TARGET_ARCHS)
  # Warning: if cmake is a subprocess of a process that is run under Rosetta, it will yield
  #  x86_64 (but probably also build for it. Therefore it should be fine.)
  set(MACOS_TARGET_ARCHS ${CMAKE_HOST_SYSTEM_PROCESSOR})
endif()
if (MACOS_TARGET_ARCHS STREQUAL "x86_64")
  set(ARCH_SUFFIX "Intel")
elseif (MACOS_TARGET_ARCHS STREQUAL "arm64")
  set(ARCH_SUFFIX "Silicon")
elseif ("x86_64" IN_LIST MACOS_TARGET_ARCHS AND "arm64" IN_LIST MACOS_TARGET_ARCHS)
  set(ARCH_SUFFIX "Universal")
else ()
  set(ARCH_SUFFIX "Unknown")
  message(WARNING "Couldn't determine MACOS_TARGET_ARCHS.")
endif()

## The core's file name with "OpenMS-" replaced by "OpenMS-MetaProSIP-"
if((DEFINED ENV{CPACK_PACKAGE_FILE_NAME}) AND (NOT "$ENV{CPACK_PACKAGE_FILE_NAME}" STREQUAL ""))
  set(CPACK_PACKAGE_FILE_NAME "$ENV{CPACK_PACKAGE_FILE_NAME}")
else()
  set(CPACK_PACKAGE_FILE_NAME "${CPACK_PACKAGE_NAME}-${OPENMS_PACKAGE_VERSION_FULLSTRING}-macOS-${ARCH_SUFFIX}")
endif()

#------------------------------------------------------------------------------
# Fixing the load paths and signing
#------------------------------------------------------------------------------
## productbuild installs every component into a staging prefix of its own, so the component
## of the tool fixes and signs what it holds itself, after its install rules (the ones here
## come after those of src/topp). Signing has to come after fixing, which invalidates
## signatures. fix_dependencies.rb only rewrites the load paths of the libraries of the core
## to @rpath/<name> (-n -c), which the RPATH of MetaProSIP (@executable_path/../lib) resolves
## in the core's lib/; nothing is copied.
set(_openms_fix "${OPENMS_HOST_DIRECTORY}/cmake/MacOSX/fix_dependencies.rb")
## The hardened runtime and a secure timestamp only for a real identity ('-' signs ad hoc, for
## packages that are not notarized; see cmake/MacOSX/codesign.cmake)
if("${CPACK_BUNDLE_APPLE_CERT_APP}" STREQUAL "-")
  set(_openms_codesign_release "")
else()
  set(_openms_codesign_release "RELEASE")
endif()
install(CODE "
  execute_process(COMMAND ${_openms_fix} -b \${CMAKE_INSTALL_PREFIX}/${INSTALL_BIN_DIR}/ -e @rpath/ -n -c
                  RESULT_VARIABLE _fix_result)
  if(NOT _fix_result EQUAL 0)
    message(FATAL_ERROR \"fix_dependencies.rb failed (\${_fix_result})\")
  endif()
  include(\"${OPENMS_HOST_DIRECTORY}/cmake/MacOSX/codesign.cmake\")
  file(GLOB _openms_tools LIST_DIRECTORIES false \"\${CMAKE_INSTALL_PREFIX}/${INSTALL_BIN_DIR}/*\")
  foreach(_tool IN LISTS _openms_tools)
    get_filename_component(_name \"\${_tool}\" NAME)
    openms_metaprosip_codesign(\"\${_tool}\" IDENTITY \"${CPACK_BUNDLE_APPLE_CERT_APP}\"
                               IDENTIFIER de.openms.TOPP.\${_name} ${_openms_codesign_release})
  endforeach()"
  COMPONENT ${OPENMS_METAPROSIP_COMPONENT})

## The components of the package (productbuild installs each listed component by name)
set(CPACK_COMPONENTS_ALL ${OPENMS_METAPROSIP_COMPONENT})
if(ENABLE_DOCS)
  list(APPEND CPACK_COMPONENTS_ALL doc_metaprosip)
endif()

## Create own target because you cannot "depend" on the internal target 'package'
add_custom_target(dist
  COMMAND cpack -G ${CPACK_GENERATOR}
  COMMENT "Building ${CPACK_GENERATOR} package"
)
