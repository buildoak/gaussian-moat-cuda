if(NOT EXISTS "${PROBE}")
  message(FATAL_ERROR "assertion probe missing: ${PROBE}")
endif()
execute_process(COMMAND "${PROBE}"
  RESULT_VARIABLE positive_rc OUTPUT_VARIABLE positive_out ERROR_VARIABLE positive_err
  TIMEOUT 5)
if(NOT "${positive_rc}" STREQUAL "0" OR NOT positive_out STREQUAL "assertion evaluated\n")
  message(FATAL_ERROR "assertion evaluation failed: ${positive_rc}: ${positive_out}${positive_err}")
endif()
execute_process(COMMAND "${PROBE}" deliberate-failure
  RESULT_VARIABLE negative_rc OUTPUT_VARIABLE negative_out ERROR_VARIABLE negative_err
  TIMEOUT 5)
# WILL_FAIL alone cannot invert an assertion's abnormal termination in CTest.
# Inspect the subprocess result and the deliberately identifiable assertion.
if("${negative_rc}" STREQUAL "0" OR
   NOT negative_err MATCHES "boundary assertion contract deliberate failure")
  message(FATAL_ERROR "deliberate assertion did not abort: ${negative_rc}: ${negative_out}${negative_err}")
endif()
message(STATUS "Assertion contract PASS: evaluated positive assertion; deliberate failure=${negative_rc}")
