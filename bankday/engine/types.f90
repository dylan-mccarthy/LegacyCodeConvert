module types
  implicit none
  ! Kind definitions
  integer, parameter :: int64 = selected_int_kind(18)
  integer, parameter :: real64 = selected_real_kind(15, 307)
  ! Exit codes per spec
  integer, parameter :: EXIT_SUCCESS = 0
  integer, parameter :: EXIT_BAD_INPUT = 2
  integer, parameter :: EXIT_PARSE_ERROR = 3
  integer, parameter :: EXIT_NUMERIC_FAIL = 4
  integer, parameter :: EXIT_OUTPUT_FAIL = 5
end module types
