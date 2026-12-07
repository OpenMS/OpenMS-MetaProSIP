# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause

## Code signing for the install rules of the macOS package (cmake/package_mac_productbuild.cmake),
## adapted from OpenMS-TOPP-GUI. Not used at configure time: those install rules include this
## file when CPack installs a component.
##
## openms_metaprosip_codesign(<path> IDENTITY <identity> [IDENTIFIER <id>] [RELEASE])
##   Signs <path>. RELEASE, for a Developer ID identity, adds the hardened runtime, which
##   notarization requires, and a secure timestamp. An ad hoc signature (identity '-') goes
##   without both: with the hardened runtime, macOS would refuse the libraries of the core in
##   MetaProSIP (library validation: they are signed by a team, an ad hoc signature has none).
##   The timestamp is requested from Apple's timestamp service over the network, where a single
##   request can fail. A failed codesign is therefore tried again (3 attempts, 10 s apart), and
##   the last failure stops the installation with the output of codesign, which CPack otherwise
##   does not show (it hides the STATUS messages of install rules).
function(openms_metaprosip_codesign _path)
  cmake_parse_arguments(PARSE_ARGV 1 _cs "RELEASE" "IDENTITY;IDENTIFIER" "")
  set(_cmd codesign --force)
  if(_cs_RELEASE)
    list(APPEND _cmd --options runtime --timestamp)
  endif()
  if(_cs_IDENTIFIER)
    list(APPEND _cmd -i "${_cs_IDENTIFIER}")
  endif()
  list(APPEND _cmd --sign "${_cs_IDENTITY}" "${_path}")
  set(_attempts 3)
  foreach(_attempt RANGE 1 ${_attempts})
    execute_process(COMMAND ${_cmd} RESULT_VARIABLE _result OUTPUT_VARIABLE _out ERROR_VARIABLE _out)
    if(_result EQUAL 0)
      return()
    endif()
    string(STRIP "${_out}" _out)
    if(_attempt LESS _attempts)
      message(WARNING "codesign failed for ${_path} (attempt ${_attempt} of ${_attempts}, exit code ${_result}), trying again: ${_out}")
      execute_process(COMMAND sleep 10)
    endif()
  endforeach()
  message(FATAL_ERROR "codesign failed for ${_path} (exit code ${_result}): ${_out}")
endfunction()
