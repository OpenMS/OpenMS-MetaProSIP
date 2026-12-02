# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

project("OpenMS_MetaProSIP_src")

#------------------------------------------------------------------------------
# The TOPP tool
#------------------------------------------------------------------------------
# Declarations accumulate in the cache, so drop what an earlier configure of this build
# directory left behind before any tool is declared.
openms_reset_topp_tools()
add_subdirectory(topp)

#------------------------------------------------------------------------------
# The tool registry of this add-on, MetaProSIP.tsv, generated from the
# openms_topp_tool() declarations of src/topp. It is installed next to the registry of
# the OpenMS core (OpenMS.tsv) into the directory that OpenMS installation keeps its
# registries in (share/OpenMS/TOOLS by default; OPENMS_TOOL_REGISTRY_DESTINATION of its
# CMake package); ToolHandler reads every *.tsv it finds there.
#------------------------------------------------------------------------------
openms_write_tool_registry("${OPENMS_TOOL_REGISTRY_BUILD_FILE}")
openms_install_tool_registry("${OPENMS_TOOL_REGISTRY_BUILD_FILE}" COMPONENT ${OPENMS_METAPROSIP_COMPONENT})

#------------------------------------------------------------------------------
# Tests
#------------------------------------------------------------------------------
if(ENABLE_TOPP_TESTING)
  add_subdirectory(tests)
endif()
