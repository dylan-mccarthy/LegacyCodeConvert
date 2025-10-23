! io.f90 CLEAN REWRITE: single module definition only
module io_mod
  use types
  use pricing
  implicit none
  private

  integer, parameter :: MAX_FIELDS = 9

  type, public :: TradeRec
     character(len=16) :: trade_id = ''
     character(len=16) :: ttype    = ''
     character(len=8)  :: ccy      = ''
     real(real64)      :: notional = 0.0_real64
     real(real64)      :: spot     = 0.0_real64
     real(real64)      :: strike   = 0.0_real64
     real(real64)      :: rate     = 0.0_real64
     real(real64)      :: vol      = 0.0_real64
     real(real64)      :: tenor    = 0.0_real64
     real(real64)      :: base_pv  = 0.0_real64
  end type TradeRec

   public :: read_positions, write_pv_csv, write_pnl_bin, append_log, write_report_json

contains

  subroutine read_positions(path, trades, ntrades, rc)
    character(len=*), intent(in) :: path
    type(TradeRec), allocatable, intent(out) :: trades(:)
    integer(int64), intent(out) :: ntrades
    integer, intent(out) :: rc
    integer :: unit, ios, count, i
    character(len=512) :: line
    logical :: exists
    rc = EXIT_SUCCESS
    ntrades = 0_int64
    inquire(file=path, exist=exists)
    if (.not. exists) then
       rc = EXIT_BAD_INPUT; return
    end if
    open(newunit=unit, file=path, status='old', action='read', iostat=ios)
    if (ios /= 0) then
       rc = EXIT_BAD_INPUT; return
    end if
    read(unit,'(A)', iostat=ios) line
    if (ios /= 0) then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    if (trim(line) /= 'trade_id,type,ccy,notional,spot,strike,rate,vol,tenor_years') then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    count = 0
    do
       read(unit,'(A)', iostat=ios) line
       if (ios /= 0) exit
       if (len_trim(line) == 0) cycle
       count = count + 1
    end do
    if (count == 0) then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    rewind(unit)
    read(unit,'(A)') line
    allocate(trades(count))
    i = 0
    do
       read(unit,'(A)', iostat=ios) line
       if (ios /= 0) exit
       if (len_trim(line) == 0) cycle
       i = i + 1
       call parse_position_line(line, trades(i), rc)
       if (rc /= EXIT_SUCCESS) exit
    end do
    ntrades = i
    if (ntrades /= count .and. rc == EXIT_SUCCESS) rc = EXIT_PARSE_ERROR
    close(unit)
  end subroutine read_positions

  subroutine parse_position_line(line, trade, rc)
    character(len=*), intent(in) :: line
    type(TradeRec), intent(inout) :: trade
    integer, intent(out) :: rc
    character(len=64) :: fields(MAX_FIELDS)
    integer :: i, p, start, lenline
    rc = EXIT_SUCCESS
    lenline = len_trim(line)
    p = 0; start = 1
    do i=1,lenline
       if (line(i:i) == ',') then
          p = p + 1
          if (p <= MAX_FIELDS) fields(p) = adjustl(line(start:i-1))
          start = i + 1
       end if
    end do
    p = p + 1
    if (p <= MAX_FIELDS) fields(p) = adjustl(line(start:lenline))
    if (p /= MAX_FIELDS) then
       rc = EXIT_PARSE_ERROR; return
    end if
    trade%trade_id = trim(fields(1))
    trade%ttype    = trim(fields(2))
    trade%ccy      = trim(fields(3))
    call to_real(fields(4), trade%notional, rc); if (rc /= EXIT_SUCCESS) return
    call to_real(fields(5), trade%spot, rc); if (rc /= EXIT_SUCCESS .and. trade%ttype == 'EQ_CALL') return
    call to_real(fields(6), trade%strike, rc); if (rc /= EXIT_SUCCESS .and. trade%ttype == 'EQ_CALL') return
    call to_real(fields(7), trade%rate, rc); if (rc /= EXIT_SUCCESS) return
    call to_real(fields(8), trade%vol, rc); if (rc /= EXIT_SUCCESS .and. trade%ttype == 'EQ_CALL') return
    call to_real(fields(9), trade%tenor, rc); if (rc /= EXIT_SUCCESS) return
    select case (trade%ttype)
    case('EQ_CALL')
       if (trade%spot <= 0 .or. trade%strike <= 0 .or. trade%vol <= 0 .or. trade%tenor <= 0 .or. trade%notional <= 0) then
          rc = EXIT_PARSE_ERROR; return
       end if
    case('ZCB')
       if (trade%notional <= 0 .or. trade%rate < 0 .or. trade%tenor <= 0) then
          rc = EXIT_PARSE_ERROR; return
       end if
    case default
       rc = EXIT_PARSE_ERROR; return
    end select
    if (trade%ttype == 'EQ_CALL') then
       trade%base_pv = black_scholes_call(trade%spot, trade%strike, trade%rate, trade%vol, trade%tenor)
    else
       trade%base_pv = zcb_price(trade%notional, trade%rate, trade%tenor)
    end if
    if (.not. is_finite(trade%base_pv)) rc = EXIT_NUMERIC_FAIL
  end subroutine parse_position_line

  logical pure function is_finite(x)
    real(real64), intent(in) :: x
    is_finite = (x == x) .and. (abs(x) < huge(x))
  end function is_finite

  subroutine to_real(field, value, rc)
    character(len=*), intent(in) :: field
    real(real64), intent(out) :: value
    integer, intent(out) :: rc
    if (trim(field) == 'NA') then
       value = 0.0_real64
       rc = EXIT_SUCCESS
       return
    end if
    read(field,*, iostat=rc) value
    if (rc /= 0) then
       rc = EXIT_PARSE_ERROR
    else
       rc = EXIT_SUCCESS
    end if
  end subroutine to_real

  subroutine write_pv_csv(path, trades, ntrades, rc)
    character(len=*), intent(in) :: path
    type(TradeRec), intent(in) :: trades(:)
    integer(int64), intent(in) :: ntrades
    integer, intent(out) :: rc
    integer :: unit, ios, i
    rc = EXIT_SUCCESS
    open(newunit=unit, file=path, status='replace', action='write', iostat=ios)
    if (ios /= 0) then
       rc = EXIT_OUTPUT_FAIL; return
    end if
    write(unit,'(A)') 'trade_id,base_pv'
    do i=1,ntrades
       write(unit,'(A,'','',ES24.16)') trim(trades(i)%trade_id), trades(i)%base_pv
    end do
    close(unit)
  end subroutine write_pv_csv

  subroutine write_pnl_bin(path, pnl, nscen, rc)
    character(len=*), intent(in) :: path
    real(real64), intent(in) :: pnl(:)
    integer(int64), intent(in) :: nscen
    integer, intent(out) :: rc
    integer :: unit, ios
    rc = EXIT_SUCCESS
    open(newunit=unit, file=path, form='unformatted', access='stream', status='replace', action='write', iostat=ios)
    if (ios /= 0) then
       rc = EXIT_OUTPUT_FAIL; return
    end if
    write(unit) nscen
    write(unit) pnl
    close(unit)
  end subroutine write_pnl_bin

  subroutine append_log(path, message)
    character(len=*), intent(in) :: path
    character(len=*), intent(in) :: message
    integer :: unit
    open(newunit=unit, file=path, status='unknown', position='append', action='write')
    write(unit,'(A)') trim(message)
    close(unit)
  end subroutine append_log

  subroutine write_report_json(path, run_id, ntrades, nscen, portfolio_pv, var95, var99, &
                               alpha95, alpha99, compiler, flags, git_commit, duration_ms, notes, rc)
    character(len=*), intent(in) :: path, run_id, compiler, flags, git_commit, notes
    integer(int64), intent(in) :: ntrades, nscen
    real(real64), intent(in) :: portfolio_pv, var95, var99, alpha95, alpha99
    integer(int64), intent(in) :: duration_ms
    integer, intent(out) :: rc
    integer :: unit, ios
    rc = EXIT_SUCCESS
    open(newunit=unit, file=path, status='replace', action='write', iostat=ios)
    if (ios /= 0) then
       rc = EXIT_OUTPUT_FAIL; return
    end if
    write(unit,'(A)') '{'
    write(unit,'(A)') '  "run_id": "'//trim(run_id)//'",'
    write(unit,'(A,I0,A)') '  "trades": ', ntrades, ','
    write(unit,'(A,I0,A)') '  "scenarios": ', nscen, ','
   write(unit,'(A,F0.6,A)') '  "portfolio_pv": ', portfolio_pv, ','
   write(unit,'(A,F0.6,A)') '  "var95": ', var95, ','
   write(unit,'(A,F0.6,A)') '  "var99": ', var99, ','
   write(unit,'(A,F0.6,A)') '  "alpha95": ', alpha95, ','
   write(unit,'(A,F0.6,A)') '  "alpha99": ', alpha99, ','
    write(unit,'(A)') '  "compiler": "'//trim(compiler)//'",'
    write(unit,'(A)') '  "flags": "'//trim(flags)//'",'
    write(unit,'(A)') '  "git_commit": "'//trim(git_commit)//'",'
    write(unit,'(A,I0,A)') '  "duration_ms": ', duration_ms, ','
    write(unit,'(A)') '  "notes": "'//trim(notes)//'"'
    write(unit,'(A)') '}'
    close(unit)
  end subroutine write_report_json

end module io_mod
