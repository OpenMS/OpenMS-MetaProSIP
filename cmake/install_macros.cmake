# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

#------------------------------------------------------------------------------
# install_tool(<target> [COMPONENT <component>])
#
# Installs a TOPP tool into ${INSTALL_BIN_DIR}, the bin/ of the OpenMS prefix it is
# installed into. The core's libraries are not installed: they belong to the core.
#
# @param target     the executable target
# @param COMPONENT  the install component (default: ${OPENMS_METAPROSIP_COMPONENT})
#------------------------------------------------------------------------------
function(install_tool tool_target_name)
  cmake_parse_arguments(_install_tool "" "COMPONENT" "" ${ARGN})
  if(_install_tool_UNPARSED_ARGUMENTS)
    message(FATAL_ERROR "install_tool(${tool_target_name}): unexpected arguments ${_install_tool_UNPARSED_ARGUMENTS}")
  endif()
  if(NOT _install_tool_COMPONENT)
    set(_install_tool_COMPONENT ${OPENMS_METAPROSIP_COMPONENT})
  endif()
  install(TARGETS ${tool_target_name}
    RUNTIME DESTINATION ${INSTALL_BIN_DIR} COMPONENT ${_install_tool_COMPONENT}
  )
endfunction()

#------------------------------------------------------------------------------
# openms_install_tool_registry(<file> COMPONENT <component>)
#
# Installs a generated tool registry (cmake/topp_tool_macros.cmake) into
# share/OpenMS/TOOLS of the prefix, next to the registry of the OpenMS core (OpenMS.tsv).
# ToolHandler reads every *.tsv it finds there; that directory holds registry files and
# nothing else.
#------------------------------------------------------------------------------
function(openms_install_tool_registry file)
  cmake_parse_arguments(_registry "" "COMPONENT" "" ${ARGN})
  if(_registry_UNPARSED_ARGUMENTS OR NOT _registry_COMPONENT)
    message(FATAL_ERROR "Usage: openms_install_tool_registry(<file> COMPONENT <component>)")
  endif()
  install(FILES "${file}"
    DESTINATION ${INSTALL_SHARE_DIR}/TOOLS
    COMPONENT ${_registry_COMPONENT}
    PERMISSIONS OWNER_WRITE OWNER_READ GROUP_READ WORLD_READ
  )
endfunction()
