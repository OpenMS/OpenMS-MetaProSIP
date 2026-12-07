# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

#------------------------------------------------------------------------------
# OpenMS-MetaProSIP: the TOPP tool MetaProSIP, an add-on to OpenMS.
#
# Built against an installed OpenMS of the same version (cmake/find_openms.cmake) and
# installed into the same prefix (same bin/ and share/OpenMS), like OpenMS-TOPP-GUI:
# libOpenMS resolves the shared data and the tool registry relative to the executable.
# MetaProSIP registers itself in share/OpenMS/TOOLS/MetaProSIP.tsv.
#------------------------------------------------------------------------------
cmake_minimum_required(VERSION 3.24 FATAL_ERROR)

## The version of this add-on is that of the OpenMS core it is built against (EXACT).
set(OPENMS_METAPROSIP_VERSION 3.7.0)

get_property(_openms_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(NOT _openms_multi_config AND NOT DEFINED CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Choose the type of build.")
endif()

project("OpenMS_MetaProSIP" VERSION ${OPENMS_METAPROSIP_VERSION} LANGUAGES CXX)

list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake/Modules")
## the NSIS script of the Windows installer (NSIS.template.in), which CPack looks for here
list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake/Windows")

if (MINGW OR MSYS)
  message(FATAL_ERROR "MSYS and/or MinGW are not supported! Please use a Visual Studio environment!")
endif()

#------------------------------------------------------------------------------
# Options
#------------------------------------------------------------------------------
option(ENABLE_TOPP_TESTING "Add the tests of MetaProSIP (TOPP tests, -write_ini/-write_ctd, tool registry)." ON)
option(ENABLE_DOCS "Add the documentation targets (doc, doc_class_only)." ON)

#------------------------------------------------------------------------------
# Version
#------------------------------------------------------------------------------
set(OPENMS_PACKAGE_VERSION_MAJOR "${PROJECT_VERSION_MAJOR}")
set(OPENMS_PACKAGE_VERSION_MINOR "${PROJECT_VERSION_MINOR}")
set(OPENMS_PACKAGE_VERSION_PATCH "${PROJECT_VERSION_PATCH}")
set(OPENMS_PACKAGE_VERSION "${PROJECT_VERSION}")
message(STATUS "Building OpenMS-MetaProSIP ${OPENMS_PACKAGE_VERSION}")

set(OPENMS_HOST_DIRECTORY "${PROJECT_SOURCE_DIR}")
set(OPENMS_HOST_BINARY_DIRECTORY "${PROJECT_BINARY_DIR}")

#------------------------------------------------------------------------------
# Compiler
#------------------------------------------------------------------------------
include(cmake/min_compiler_versions.cmake)
include(cmake/compiler_flags.cmake)

if (NOT CMAKE_CXX_VISIBILITY_PRESET)
  set(CMAKE_CXX_VISIBILITY_PRESET "hidden")
endif()
set(CMAKE_VISIBILITY_INLINES_HIDDEN 1)

option(ENABLE_IPO "Enable interprocedural optimizations (LTO)" OFF)
if(ENABLE_IPO)
  include(CheckIPOSupported)
  check_ipo_supported(RESULT _ipo_supported OUTPUT _ipo_output)
  if(_ipo_supported)
    set(CMAKE_INTERPROCEDURAL_OPTIMIZATION TRUE)
  else()
    message(SEND_ERROR "IPO/LTO is not supported: ${_ipo_output}")
  endif()
endif()

option(ADDRESS_SANITIZER "Enable AddressSanitizer mode (quite slow)." OFF)
include(${PROJECT_SOURCE_DIR}/cmake/AddressSanitizer.cmake)

#------------------------------------------------------------------------------
# Build system macros
#------------------------------------------------------------------------------
include(${PROJECT_SOURCE_DIR}/cmake/build_system_macros.cmake)
include(${PROJECT_SOURCE_DIR}/cmake/install_macros.cmake)

#------------------------------------------------------------------------------
# Packaging: an add-on package, installed on top of the package of the OpenMS core of
# the same version (into its prefix). OpenMS/OpenMS-Distribution builds a combined DEB of
# OpenMS and its add-ons from the install components of this project, and combined
# Windows and macOS installers from the installers of the core and the add-ons.
#------------------------------------------------------------------------------
set(VALID_PACKAGE_TYPES "none" # make/make install
                        "deb"  # Debian package, installed on top of the openms package
                        "rpm"  # RPM package, installed on top of the openms package
                        "pkg"  # macOS productbuild installer, installed into the OpenMS folder
                        "nsis") # Windows installer, installed into the OpenMS installation
set(PACKAGE_TYPE "none" CACHE STRING "Package type: ${VALID_PACKAGE_TYPES}")
message(STATUS "Package type is '${PACKAGE_TYPE}'")
is_valid_package(${PACKAGE_TYPE})

## The install component of the tool and its registry entry
set(OPENMS_METAPROSIP_COMPONENT MetaProSIP)

## macOS code signing (as for the packages of OpenMS and OpenMS-TOPP-GUI; MetaProSIP loads
## the libraries of the core, which the hardened runtime allows only if both are signed by
## the same team)
##   SIGNING_IDENTITY - Developer ID Application certificate identity
##   CPACK_PRODUCTBUILD_IDENTITY_NAME - Developer ID Installer certificate identity (for .pkg)
if("${PACKAGE_TYPE}" STREQUAL "pkg")
  if (NOT DEFINED SIGNING_IDENTITY OR "${SIGNING_IDENTITY}" STREQUAL "" OR "${SIGNING_IDENTITY}" STREQUAL "-")
    message(WARNING "Trying to create a macOS package without SIGNING_IDENTITY being set. "
                    "Using the ad hoc identity. The package will NOT be notarized.")
    set(CPACK_BUNDLE_APPLE_CERT_APP "-")
  else()
    set(CPACK_BUNDLE_APPLE_CERT_APP "${SIGNING_IDENTITY}")
    message(STATUS "Code signing identity: ${SIGNING_IDENTITY}")
  endif()
endif()

#------------------------------------------------------------------------------
# Build and install layout: the one of the OpenMS core, so that MetaProSIP installed
# into the core's prefix finds the core's libraries, shared data and tool registry.
#------------------------------------------------------------------------------
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/bin")
set(OPENMS_BINARY_DIR "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}")
set(OPENMS_TOOL_REGISTRY_BUILD_DIR "${PROJECT_BINARY_DIR}/share/OpenMS/TOOLS")
set(OPENMS_TOOL_REGISTRY_BUILD_FILE "${OPENMS_TOOL_REGISTRY_BUILD_DIR}/MetaProSIP.tsv")

set(INSTALL_BIN_DIR bin CACHE PATH "Installation directory for executables")
set(INSTALL_SHARE_DIR share/OpenMS CACHE PATH "Installation directory for shared data")
set(INSTALL_DOC_DIR share/doc CACHE PATH "Installation directory for documentation")
if(WIN32)
  set(DEF_INSTALL_LIB_DIR bin)
else()
  set(DEF_INSTALL_LIB_DIR lib)
endif()
set(INSTALL_LIB_DIR ${DEF_INSTALL_LIB_DIR} CACHE PATH "Installation directory of the libraries of the OpenMS core (for the RPATH)")
file(RELATIVE_PATH INSTALL_LIB_PATH_REL_TO_BIN /${INSTALL_BIN_DIR} /${INSTALL_LIB_DIR})

#------------------------------------------------------------------------------
# RPATH: installed into the core's prefix, MetaProSIP finds the core's libraries next
# to its own bin/ ($ORIGIN/../lib). An installation without a package (PACKAGE_TYPE
# none) also keeps the directories of the linked libraries, so that it runs wherever
# the core is.
#------------------------------------------------------------------------------
if(UNIX)
  if(NOT DEFINED CMAKE_SKIP_BUILD_RPATH)
    set(CMAKE_SKIP_BUILD_RPATH FALSE)
  endif()
  if(NOT DEFINED CMAKE_MACOSX_RPATH)
    set(CMAKE_MACOSX_RPATH TRUE)
  endif()
  if(NOT DEFINED CMAKE_BUILD_WITH_INSTALL_RPATH)
    set(CMAKE_BUILD_WITH_INSTALL_RPATH FALSE)
    set(CMAKE_BUILD_WITH_INSTALL_NAME_DIR FALSE)
  endif()
  if (NOT DEFINED CMAKE_INSTALL_RPATH_USE_LINK_PATH AND "${PACKAGE_TYPE}" STREQUAL "none")
    set(CMAKE_INSTALL_RPATH_USE_LINK_PATH TRUE)
  endif()
  if(NOT DEFINED CMAKE_INSTALL_RPATH)
    if (APPLE)
      set(CMAKE_INSTALL_RPATH "@executable_path/${INSTALL_LIB_PATH_REL_TO_BIN}/")
    else()
      set(CMAKE_INSTALL_RPATH "$ORIGIN/${INSTALL_LIB_PATH_REL_TO_BIN}/")
    endif()
  endif()
endif()

if (MSVC)
  if(NOT DEFINED CMAKE_DEBUG_POSTFIX)
    set(CMAKE_DEBUG_POSTFIX "d")
  endif()
endif()

#------------------------------------------------------------------------------
# The OpenMS core (an installation or the SDK of the same version)
#------------------------------------------------------------------------------
include(cmake/find_openms.cmake)

if(ENABLE_DOCS)
  find_package(Doxygen)
endif()

#------------------------------------------------------------------------------
# The tool, its registry entry and its tests
#------------------------------------------------------------------------------
enable_testing()
add_subdirectory(src)

#------------------------------------------------------------------------------
# Documentation
#------------------------------------------------------------------------------
if(ENABLE_DOCS)
  add_subdirectory(doc)
endif()

#------------------------------------------------------------------------------
# License of this add-on, installed next to the core's
#------------------------------------------------------------------------------
install(FILES "${PROJECT_SOURCE_DIR}/LICENSE"
  DESTINATION ${INSTALL_DOC_DIR}/OpenMS-MetaProSIP
  COMPONENT ${OPENMS_METAPROSIP_COMPONENT}
  RENAME LICENSE.txt
  PERMISSIONS OWNER_WRITE OWNER_READ GROUP_READ WORLD_READ
)

#------------------------------------------------------------------------------
# Packages
#------------------------------------------------------------------------------
if(NOT "${PACKAGE_TYPE}" STREQUAL "none")
  include(cmake/package_general.cmake)
  if("${PACKAGE_TYPE}" STREQUAL "rpm")
    set(CPACK_GENERATOR "RPM")
    include(cmake/package_rpm.cmake)
  elseif("${PACKAGE_TYPE}" STREQUAL "deb")
    set(CPACK_GENERATOR "DEB")
    include(cmake/package_deb.cmake)
  elseif("${PACKAGE_TYPE}" STREQUAL "pkg")
    set(CPACK_GENERATOR "productbuild")
    include(cmake/package_mac_productbuild.cmake)
  elseif("${PACKAGE_TYPE}" STREQUAL "nsis")
    set(CPACK_GENERATOR "NSIS")
    include(cmake/package_nsis.cmake)
  endif()
  include(CPack)
  include(cmake/package_components.cmake)
endif()

include(cmake/messages.cmake)
