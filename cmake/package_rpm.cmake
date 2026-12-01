# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

## The RPM package openms-metaprosip. It installs into /usr (CPack's default prefix), like
## the package openms of the core, and requires exactly the openms of the same version.
set(CPACK_RPM_PACKAGE_NAME "openms-metaprosip")
set(CPACK_RPM_PACKAGE_VENDOR "OpenMS Inc <info@openms.de>")
## The core's file name with "OpenMS-" replaced by "OpenMS-MetaProSIP-"
if((DEFINED ENV{CPACK_PACKAGE_FILE_NAME}) AND (NOT "$ENV{CPACK_PACKAGE_FILE_NAME}" STREQUAL ""))
  set(CPACK_PACKAGE_FILE_NAME "$ENV{CPACK_PACKAGE_FILE_NAME}")
else()
  set(CPACK_PACKAGE_FILE_NAME "${CPACK_PACKAGE_NAME}-${OPENMS_PACKAGE_VERSION_FULLSTRING}-RedHat-Linux-${CMAKE_SYSTEM_PROCESSOR}")
endif()
## Version and release as the core's RPM has them (CPack's defaults: the numeric version and
## release 1), so that the requirement below matches it.
set(CPACK_RPM_PACKAGE_REQUIRES "openms = ${CPACK_PACKAGE_VERSION}")
## Until 3.7.0 the package openms contained MetaProSIP.
set(CPACK_RPM_PACKAGE_CONFLICTS "openms < 3.7.0")
set(CPACK_RPM_PACKAGE_DEBUG ON)
## The binary can reach the staging tree with empty RUNPATH entries, which the loader reads
## as the current working directory (cmake/cpack_clean_runpath.cmake explains how); as for
## the DEB, the script removes them.
list(APPEND CPACK_PRE_BUILD_SCRIPTS "${CMAKE_CURRENT_LIST_DIR}/cpack_clean_runpath.cmake")
set(CPACK_COMPONENTS_ALL ${OPENMS_METAPROSIP_COMPONENT})
if(ENABLE_DOCS)
  list(APPEND CPACK_COMPONENTS_ALL doc_metaprosip)
endif()
set(CPACK_RPM_COMPONENT_INSTALL ON)
set(CPACK_COMPONENTS_GROUPING ALL_COMPONENTS_IN_ONE)
## The directories the package shares with the system and with the openms package are not
## owned by it.
list(APPEND CPACK_RPM_EXCLUDE_FROM_AUTO_FILELIST_ADDITION
     /usr/share/OpenMS /usr/share/OpenMS/TOOLS /usr/share/doc)
set(CPACK_RPM_PACKAGE_LICENSE "BSD-3-Clause")
set(CPACK_RPM_PACKAGE_URL "https://github.com/OpenMS/OpenMS-MetaProSIP")
set(CPACK_RPM_PACKAGE_AUTOREQPROV ON)
set(CPACK_RPM_COMPRESSION_TYPE xz)
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "protein-SIP analysis (MetaProSIP) for OpenMS")
set(CPACK_RPM_PACKAGE_DESCRIPTION "OpenMS is a package for LC/MS data management and analysis.
This package contains the TOPP tool MetaProSIP, which detects labeled peptides in protein-SIP
experiments and infers their stable isotope incorporation. The TOPP tools and the OpenMS
library are in the package openms.")

## Create own target because you cannot "depend" on the internal target 'package'
add_custom_target(dist
  COMMAND cpack -G ${CPACK_GENERATOR}
  COMMENT "Building ${CPACK_GENERATOR} package"
)
