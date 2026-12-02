# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------

## The install components of this add-on. The OpenMS core is not part of them.
##   MetaProSIP         the tool, its tool registry MetaProSIP.tsv and the license
##   doc_metaprosip     the documentation of MetaProSIP (if it was built)
## A combined installer of OpenMS and its add-ons (OpenMS/OpenMS-Distribution) installs
## these components into the core's prefix.

cpack_add_component(${OPENMS_METAPROSIP_COMPONENT}
                DISPLAY_NAME "MetaProSIP"
                DESCRIPTION "MetaProSIP: detection of labeled peptides and inference of stable isotope incorporation in protein-SIP experiments."
                REQUIRED
                )

cpack_add_component(doc_metaprosip
                DISPLAY_NAME "MetaProSIP documentation"
                DESCRIPTION "Documentation of MetaProSIP."
                )
