# Postflight reports rejected records on stdout. The other checkers use stderr.
execute_process(COMMAND "${CHECKER}" ${ARGS}
  RESULT_VARIABLE status OUTPUT_VARIABLE output ERROR_VARIABLE error)
string(FIND "${output}\n${error}" "${REASON}" found)
if(NOT "${status}" STREQUAL "1" OR found EQUAL -1)
  message(FATAL_ERROR "Expected exit 1 containing '${REASON}', got exit ${status}\n${output}${error}")
endif()
