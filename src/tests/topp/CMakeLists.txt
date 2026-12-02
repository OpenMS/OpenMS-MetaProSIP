# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Andreas Bertsch, Chris Bielow, Timo Sachsenberg $
# --------------------------------------------------------------------------

project("OpenMS_MetaProSIP_TOPP_tests")

#------------------------------------------------------------------------------
# Tests of the TOPP tools of this repository (${TOPP_TOOLS}), declared like those of
# the TOPP tools in OpenMS' src/tests/topp/CMakeLists.txt, where they came from.
#
# Naming scheme: TOPP_<tool>_<num>[_out<num>]; a test that checks the output of
# another one with FuzzyDiff DEPENDS on it.
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# General settings
#------------------------------------------------------------------------------
set(DATA_DIR_TOPP ${PROJECT_SOURCE_DIR})
set(TESTS_TEMP_DIR "${PROJECT_BINARY_DIR}/tmp_path")
file(MAKE_DIRECTORY "${TESTS_TEMP_DIR}")
## FuzzyDiff of the OpenMS core (src/tests/CMakeLists.txt); empty if there is none
set(DIFF ${OPENMS_FUZZYDIFF} -test -ini ${DATA_DIR_TOPP}/FuzzyDiff.ini)

## the tests that run the tools of this build, and those that run FuzzyDiff of the core
set(_tool_tests)
set(_diff_tests)

#------------------------------------------------------------------------------
# The generated tool registry (MetaProSIP.tsv) has to be something ToolHandler can
# read, and carry every declared tool.
#------------------------------------------------------------------------------
add_test(NAME TOPP_MetaProSIP_tool_registry_is_readable
         COMMAND ${CMAKE_COMMAND}
         -DREGISTRY_FILE=${OPENMS_TOOL_REGISTRY_BUILD_FILE}
         "-DTOOLS=${TOPP_TOOLS}"
         -P "${DATA_DIR_TOPP}/check_tool_registry.cmake")

#------------------------------------------------------------------------------
# -write_ini and -write_ctd of each tool
#------------------------------------------------------------------------------
foreach(i ${TOPP_TOOLS})
  add_test(NAME "TOPPWRITEINI_${i}" COMMAND ${i} -test -write_ini "${TESTS_TEMP_DIR}/${i}.tmp.ini")
  add_test(NAME "TOPPWRITEINI_${i}_SectionName" COMMAND ${CMAKE_COMMAND} -DNAME=${i} -DFILE=${TESTS_TEMP_DIR}/${i}.tmp.ini -P "${DATA_DIR_TOPP}/check_ini.cmake")
  set_tests_properties("TOPPWRITEINI_${i}_SectionName" PROPERTIES DEPENDS "TOPPWRITEINI_${i}")
  add_test(NAME "TOPPWRITECTD_${i}" COMMAND ${i} -test -write_ctd "${TESTS_TEMP_DIR}/")
  list(APPEND _tool_tests "TOPPWRITEINI_${i}" "TOPPWRITECTD_${i}")
endforeach()

#------------------------------------------------------------------------------
# MetaProSIP tests (single SIP feature with approx. RIA of 1% and 37%)
#------------------------------------------------------------------------------
add_test(NAME "TOPP_MetaProSIP_1" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_1_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_1_output_2.tmp.csv)
list(APPEND _tool_tests "TOPP_MetaProSIP_1")
if(OPENMS_FUZZYDIFF)
  add_test(NAME "TOPP_MetaProSIP_1_out1" COMMAND ${DIFF} -in1 ${TESTS_TEMP_DIR}/MetaProSIP_1_output_1.tmp.csv -in2 ${DATA_DIR_TOPP}/MetaProSIP_1_output_1.csv)
  set_tests_properties("TOPP_MetaProSIP_1_out1" PROPERTIES DEPENDS "TOPP_MetaProSIP_1")
  add_test(NAME "TOPP_MetaProSIP_1_out2" COMMAND ${DIFF} -in1 ${TESTS_TEMP_DIR}/MetaProSIP_1_output_2.tmp.csv -in2 ${DATA_DIR_TOPP}/MetaProSIP_1_output_2.csv)
  set_tests_properties("TOPP_MetaProSIP_1_out2" PROPERTIES DEPENDS "TOPP_MetaProSIP_1")
  list(APPEND _diff_tests "TOPP_MetaProSIP_1_out1" "TOPP_MetaProSIP_1_out2")
else()
  message(STATUS "TOPP_MetaProSIP_1_out1 and TOPP_MetaProSIP_1_out2 are left out (no FuzzyDiff).")
endif()
# reject non-positive heat map bin counts: 0 makes the bin vector empty (out-of-bounds write) and
# negative values wrap to a huge Size when stored as 'n_heatmap_bins' (see createBinnedPeptideRIAData_)
add_test(NAME "TOPP_MetaProSIP_2" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_2_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_2_output_2.tmp.csv -heatmap_bins 0)
# assert the specific parse-time rejection diagnostic, not just any non-zero exit
# (PASS_REGULAR_EXPRESSION ignores the exit code; it cannot be combined with WILL_FAIL, which would invert a regex match)
set_tests_properties("TOPP_MetaProSIP_2" PROPERTIES PASS_REGULAR_EXPRESSION "heatmap_bins;Out of valid range") ## bins must be >= 1
add_test(NAME "TOPP_MetaProSIP_3" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_3_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_3_output_2.tmp.csv -heatmap_bins -1)
set_tests_properties("TOPP_MetaProSIP_3" PROPERTIES PASS_REGULAR_EXPRESSION "heatmap_bins;Out of valid range") ## negative wraps to a huge Size
list(APPEND _tool_tests "TOPP_MetaProSIP_2" "TOPP_MetaProSIP_3")

# a second feature whose only identification has no hits is skipped: the results are those of test 1
add_test(NAME "TOPP_MetaProSIP_4" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_2_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_4_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_4_output_2.tmp.csv)
list(APPEND _tool_tests "TOPP_MetaProSIP_4")
if(OPENMS_FUZZYDIFF)
  add_test(NAME "TOPP_MetaProSIP_4_out1" COMMAND ${DIFF} -in1 ${TESTS_TEMP_DIR}/MetaProSIP_4_output_1.tmp.csv -in2 ${DATA_DIR_TOPP}/MetaProSIP_1_output_1.csv)
  set_tests_properties("TOPP_MetaProSIP_4_out1" PROPERTIES DEPENDS "TOPP_MetaProSIP_4")
  add_test(NAME "TOPP_MetaProSIP_4_out2" COMMAND ${DIFF} -in1 ${TESTS_TEMP_DIR}/MetaProSIP_4_output_2.tmp.csv -in2 ${DATA_DIR_TOPP}/MetaProSIP_1_output_2.csv)
  set_tests_properties("TOPP_MetaProSIP_4_out2" PROPERTIES DEPENDS "TOPP_MetaProSIP_4")
  list(APPEND _diff_tests "TOPP_MetaProSIP_4_out1" "TOPP_MetaProSIP_4_out2")
endif()

# reject a negative merge window: the merge loops would start behind their end
add_test(NAME "TOPP_MetaProSIP_5" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_5_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_5_output_2.tmp.csv -weight_merge_window -1)
set_tests_properties("TOPP_MetaProSIP_5" PROPERTIES PASS_REGULAR_EXPRESSION "weight_merge_window;Out of valid range")
list(APPEND _tool_tests "TOPP_MetaProSIP_5")

# averagine pseudo-features for the unidentified MS2 spectra of the input: with 18O labeling the
# decomposition read past the isotopic patterns (one per oxygen instead of one per isotopic trace)
add_test(NAME "TOPP_MetaProSIP_6" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_6_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_6_output_2.tmp.csv -use_averagine_ids -labeling_element O)
add_test(NAME "TOPP_MetaProSIP_7" COMMAND MetaProSIP -test -in_mzML ${DATA_DIR_TOPP}/MetaProSIP_1_input.mzML -in_fasta ${DATA_DIR_TOPP}/MetaProSIP_1_input.fasta -in_featureXML ${DATA_DIR_TOPP}/MetaProSIP_1_input.featureXML -out_csv ${TESTS_TEMP_DIR}/MetaProSIP_7_output_1.tmp.csv -out_peptide_centric_csv ${TESTS_TEMP_DIR}/MetaProSIP_7_output_2.tmp.csv -use_averagine_ids)
list(APPEND _tool_tests "TOPP_MetaProSIP_6" "TOPP_MetaProSIP_7")

openms_metaprosip_test_environment(${_tool_tests})
if(_diff_tests)
  ## FuzzyDiff is a tool of the core: no tool registry of this build
  openms_metaprosip_test_environment(NO_REGISTRY ${_diff_tests})
endif()
