module risk_mod
   use types
   use io_mod
   use pricing
   implicit none
   private
   public :: compute_pnl, compute_var, sort_real
contains
   subroutine compute_pnl(trades, ntrades, ds, dr, nscen, pnl, rc)
      type(TradeRec), intent(in) :: trades(:)
    integer(int64), intent(in) :: ntrades
    real(real64), intent(in) :: ds(:), dr(:)
    integer(int64), intent(in) :: nscen
    real(real64), allocatable, intent(out) :: pnl(:)
    integer, intent(out) :: rc
    integer(int64) :: i, j
    real(real64) :: base_total, pv, pv_total
    rc = EXIT_SUCCESS
    allocate(pnl(nscen))
    base_total = 0.0_real64
    do i=1,ntrades
       base_total = base_total + trades(i)%base_pv
    end do
    !$omp parallel do default(shared) private(j, pv_total, pv, i) schedule(static)
    do j=1,nscen
       pv_total = 0.0_real64
       do i=1,ntrades
          select case (trades(i)%ttype)
          case('EQ_CALL')
         pv = black_scholes_call( &
            trades(i)%spot * (1.0_real64 + ds(j)), &
            trades(i)%strike, &
            trades(i)%rate + dr(j), &
            trades(i)%vol, &
            trades(i)%tenor)
          case('ZCB')
             pv = zcb_price(trades(i)%notional, trades(i)%rate+dr(j), trades(i)%tenor)
          end select
          pv_total = pv_total + pv
       end do
       pnl(j) = pv_total - base_total
    end do
    !$omp end parallel do
  end subroutine compute_pnl

  subroutine compute_var(pnl, nscen, alpha95, alpha99, var95, var99)
    real(real64), intent(in) :: pnl(:)
    integer(int64), intent(in) :: nscen
    real(real64), intent(in) :: alpha95, alpha99
    real(real64), intent(out) :: var95, var99
    real(real64), allocatable :: sorted(:)
    integer(int64) :: k95, k99
    allocate(sorted(nscen))
    sorted = pnl
    call sort_real(sorted)
    k95 = floor((1.0_real64 - alpha95) * real(nscen, real64))
    if (k95 < 1_int64) k95 = 1_int64
    k99 = floor((1.0_real64 - alpha99) * real(nscen, real64))
    if (k99 < 1_int64) k99 = 1_int64
    var95 = -sorted(k95)
    var99 = -sorted(k99)
  end subroutine compute_var

  subroutine sort_real(a)
    real(real64), intent(inout) :: a(:)
    if (size(a) > 1) call quicksort(a, 1, size(a))
  end subroutine sort_real

  recursive subroutine quicksort(a, lo, hi)
    real(real64), intent(inout) :: a(:)
    integer, intent(in) :: lo, hi
    integer :: p
    if (lo < hi) then
       call partition(a, lo, hi, p)
       call quicksort(a, lo, p-1)
       call quicksort(a, p+1, hi)
    end if
  end subroutine quicksort

  subroutine partition(a, lo, hi, p)
    real(real64), intent(inout) :: a(:)
    integer, intent(in) :: lo, hi
    integer, intent(out) :: p
    real(real64) :: pivot, tmp
    integer :: i, j
    pivot = a(hi)
    i = lo - 1
    do j = lo, hi-1
       if (a(j) <= pivot) then
          i = i + 1
          tmp = a(i); a(i) = a(j); a(j) = tmp
       end if
    end do
    tmp = a(i+1); a(i+1) = a(hi); a(hi) = tmp
    p = i + 1
  end subroutine partition

end module risk_mod
