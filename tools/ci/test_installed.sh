#!/usr/bin/env bash
# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------
#
# Tests MetaProSIP as installed into an OpenMS prefix: the TOPP test 1 of
# src/tests/topp/CMakeLists.txt (same inputs, reference files and FuzzyDiff tolerances),
# run with the installed executable, the installed tool registry and the FuzzyDiff of the
# installed core, in a clean environment (no OPENMS_* variables, no LD_LIBRARY_PATH): what
# a user of the installation gets.
#
#   test_installed.sh <prefix> <fixtures>
#     <prefix>    the installation prefix (e.g. /usr), with bin/MetaProSIP, bin/FuzzyDiff
#                 and share/OpenMS/TOOLS/*.tsv
#     <fixtures>  src/tests/topp of this repository (inputs, reference files, FuzzyDiff.ini)
set -euo pipefail
shopt -s nullglob

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <prefix> <fixtures>" >&2
  exit 2
fi
prefix=$1
fixtures=$2

tool="$prefix/bin/MetaProSIP"
diff_tool="$prefix/bin/FuzzyDiff"
registry_dir="$prefix/share/OpenMS/TOOLS"
for f in "$tool" "$diff_tool"; do
  if [[ ! -x "$f" ]]; then
    echo "ERROR: $f is not installed (or not executable)" >&2
    exit 1
  fi
done
if [[ ! -f "$registry_dir/MetaProSIP.tsv" ]]; then
  echo "ERROR: the tool registry $registry_dir/MetaProSIP.tsv is not installed" >&2
  exit 1
fi

# exactly one registration of MetaProSIP across all registry files: a second one (a core
# that still contains the tool) makes ToolHandler reject every TOPP tool
registries=("$registry_dir"/*.tsv)
hits=$(awk -F '\t' '$1 == "MetaProSIP" { n++ } END { print n + 0 }' "${registries[@]}")
if [[ "$hits" -ne 1 ]]; then
  echo "ERROR: MetaProSIP is registered $hits times in ${registries[*]}" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
clean_env=(env -u OPENMS_DATA_PATH -u OPENMS_TOOL_REGISTRY_PATH -u OPENMS_TTD_INTERNAL_PATH -u LD_LIBRARY_PATH)

"${clean_env[@]}" "$tool" -test \
  -in_mzML "$fixtures/MetaProSIP_1_input.mzML" \
  -in_fasta "$fixtures/MetaProSIP_1_input.fasta" \
  -in_featureXML "$fixtures/MetaProSIP_1_input.featureXML" \
  -out_csv group.csv -out_peptide_centric_csv peptide.csv
"${clean_env[@]}" "$diff_tool" -test -ini "$fixtures/FuzzyDiff.ini" \
  -in1 group.csv -in2 "$fixtures/MetaProSIP_1_output_1.csv"
"${clean_env[@]}" "$diff_tool" -test -ini "$fixtures/FuzzyDiff.ini" \
  -in1 peptide.csv -in2 "$fixtures/MetaProSIP_1_output_2.csv"

echo "MetaProSIP installed in $prefix reproduces both reference CSVs."
