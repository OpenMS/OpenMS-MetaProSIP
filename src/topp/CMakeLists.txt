# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

project("OpenMS_MetaProSIP_TOPP")

#------------------------------------------------------------------------------
# The TOPP tools of this repository, built from <Name>.cpp like those of the OpenMS core
# (src/topp/CMakeLists.txt there). executables.cmake declares each tool with
# openms_topp_tool(), which appends it to TOPP_TOOLS and records its category; the
# registry is generated from those declarations in src/CMakeLists.txt.
#------------------------------------------------------------------------------
include(executables.cmake)
foreach(i ${TOPP_TOOLS})
  add_executable(${i} ${i}.cpp)
  ## the TOPP tool framework (TOPPBase), which brings OpenMS::OpenMS
  target_link_libraries(${i} OpenMS::OpenMS_CLI)
  openms_add_executable_compiler_flags(${i})
  openms_link_mimalloc(${i})
  install_tool(${i})
endforeach()

## Boost is private to the OpenMS library; MetaProSIP uses Boost.Math (header-only)
target_link_libraries(MetaProSIP Boost::boost)
