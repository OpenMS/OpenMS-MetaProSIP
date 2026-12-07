# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

#------------------------------------------------------------------------------
# Settings common to the packages of this add-on (deb, rpm, nsis, pkg). The packages
# contain MetaProSIP only: the OpenMS core (libraries, TOPP tools, shared data) comes from
# the core's own package of the same version, which they require and install into (same
# prefix, same bin/ and share/OpenMS), so they never contain a file the core installs.
#------------------------------------------------------------------------------
set(CPACK_PACKAGE_NAME "OpenMS-MetaProSIP")
set(CPACK_PACKAGE_VENDOR "OpenMS.de")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "MetaProSIP - protein-SIP analysis for OpenMS")
set(CPACK_PACKAGE_VERSION "${OPENMS_PACKAGE_VERSION}")
set(CPACK_PACKAGE_VERSION_MAJOR "${OPENMS_PACKAGE_VERSION_MAJOR}")
set(CPACK_PACKAGE_VERSION_MINOR "${OPENMS_PACKAGE_VERSION_MINOR}")
set(CPACK_PACKAGE_VERSION_PATCH "${OPENMS_PACKAGE_VERSION_PATCH}")
## the folder of the core installation, which the packages install into
set(CPACK_PACKAGE_INSTALL_DIRECTORY "OpenMS-${OPENMS_PACKAGE_VERSION_FULLSTRING}")
set(CPACK_PACKAGE_DESCRIPTION_FILE ${PROJECT_SOURCE_DIR}/cmake/OpenMSPackageDescriptionFile.txt)
## (CPack copies these into the resources of the macOS installer, which needs file name
## extensions it knows)
set(CPACK_RESOURCE_FILE_LICENSE ${PROJECT_BINARY_DIR}/License.txt)
configure_file(${PROJECT_SOURCE_DIR}/LICENSE ${CPACK_RESOURCE_FILE_LICENSE} COPYONLY)
set(CPACK_RESOURCE_FILE_WELCOME ${PROJECT_SOURCE_DIR}/cmake/OpenMSPackageResourceWelcomeFile.txt)
set(CPACK_RESOURCE_FILE_README ${PROJECT_SOURCE_DIR}/cmake/OpenMSPackageResourceReadme.txt)
set(CPACK_STRIP_FILES TRUE) # to save some space in the packages
