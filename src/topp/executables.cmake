### The TOPP tools of this repository.
###
### openms_topp_tool(<Name> <Category>) declares one tool: the build produces it from
### <Name>.cpp, and the tool registry of this add-on (MetaProSIP.tsv) lists it under the
### TOPPAS category <Category>. Use one of the categories of the OpenMS core
### (doc/doxygen/public/TOPP.doxygen of OpenMS).

openms_topp_tool(MetaProSIP                       "Quantitation")
