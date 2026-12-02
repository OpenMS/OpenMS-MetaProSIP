# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

add_custom_target(targets
                  COMMAND ${CMAKE_COMMAND} -E echo ""
                  COMMAND ${CMAKE_COMMAND} -E echo "=========================================================================="
                  COMMAND ${CMAKE_COMMAND} -E echo ""
                  COMMAND ${CMAKE_COMMAND} -E echo "The following targets are available:"
                  COMMAND ${CMAKE_COMMAND} -E echo "    all/ALL_BUILD   builds MetaProSIP"
                  COMMAND ${CMAKE_COMMAND} -E echo "    test/RUN_TESTS  runs the tests (ctest)"
                  COMMAND ${CMAKE_COMMAND} -E echo "    doc             builds the documentation of MetaProSIP"
                  COMMAND ${CMAKE_COMMAND} -E echo "    package         builds the package (configure with -DPACKAGE_TYPE=deb or rpm)"
                  COMMAND ${CMAKE_COMMAND} -E echo ""
                  COMMAND ${CMAKE_COMMAND} -E echo "=========================================================================="
                  COMMAND ${CMAKE_COMMAND} -E echo ""
                  COMMENT "The most important targets of OpenMS-MetaProSIP"
                  VERBATIM)

message(STATUS "")
message(STATUS "-----------------------------------------------------------------")
message(STATUS "")
message(STATUS "You have successfully configured OpenMS-MetaProSIP ${OPENMS_PACKAGE_VERSION}")
message(STATUS "against OpenMS ${OpenMS_VERSION} (${OpenMS_DIR}).")
message(STATUS "")
message(STATUS "For a list of the most important targets, build the target 'targets'.")
message(STATUS "")
message(STATUS "-----------------------------------------------------------------")
message(STATUS "")
