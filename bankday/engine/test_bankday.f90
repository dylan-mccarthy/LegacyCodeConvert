program test_bankday
   use types
   use pricing
   use io_mod
   use scenarios_mod
   use risk_mod
  implicit none
  integer :: rc
  type(TradeRec), allocatable :: trades(:)
  integer(int64) :: ntrades
  real(real64), allocatable :: ds(:), dr(:), pnl(:)
  integer(int64) :: nscen
  real(real64) :: var95, var99
  real(real64) :: alpha95, alpha99
  real(real64) :: call_price
  alpha95 = 0.95_real64
  alpha99 = 0.99_real64

  ! Basic pricing check
  call_price = black_scholes_call(100.0_real64, 100.0_real64, 0.02_real64, 0.20_real64, 0.5_real64)
  if (call_price <= 0.0_real64) then
     print *, 'FAIL: call price non-positive'
     stop 1
  end if

  ! Read sample positions
  call read_positions('../data/positions.csv', trades, ntrades, rc)
  if (rc /= EXIT_SUCCESS) then
     print *, 'FAIL: read_positions rc=', rc
     stop rc
  end if

  ! Read sample scenarios
  call read_scenarios('../data/scenarios.csv', ds, dr, nscen, rc)
  if (rc /= EXIT_SUCCESS) then
     print *, 'FAIL: read_scenarios rc=', rc
     stop rc
  end if

  call compute_pnl(trades, ntrades, ds, dr, nscen, pnl, rc)
  if (rc /= EXIT_SUCCESS) then
     print *, 'FAIL: compute_pnl rc=', rc
     stop rc
  end if

  call compute_var(pnl, nscen, alpha95, alpha99, var95, var99)
  if (var95 < 0.0_real64 .or. var99 < 0.0_real64) then
     print *, 'FAIL: VaR values negative'
     stop 2
  end if

  print *, 'OK: tests passed. call_price=', call_price, ' ntrades=', ntrades, ' nscen=', nscen, ' var95=', var95, ' var99=', var99
  stop 0
end program test_bankday
