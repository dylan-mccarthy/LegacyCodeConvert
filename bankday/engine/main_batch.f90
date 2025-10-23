program bankday_batch
   use types
   use io_mod
   use scenarios_mod
   use risk_mod
   use version
  implicit none
  character(len=256) :: positions_path, scenarios_path, out_dir
  real(real64) :: alpha95, alpha99
  integer :: iarg, nargs
  integer :: rc
   type(TradeRec), allocatable :: trades(:)
  integer(int64) :: ntrades
  real(real64), allocatable :: ds(:), dr(:), pnl(:)
  integer(int64) :: nscen
  real(real64) :: var95, var99, portfolio_pv
  integer(int64) :: t_start, t_end, rate_clk
  character(len=64) :: compiler, flags, git_commit
  character(len=64) :: run_id
  character(len=256) :: pv_path, pnl_path, report_path, log_path
  integer(int64) :: duration_ms

  call timestamp_iso(run_id)
  positions_path = ''
  scenarios_path = ''
  out_dir = './out'
  alpha95 = 0.95_real64
  alpha99 = 0.99_real64

  nargs = command_argument_count()
  iarg = 1
  do while (iarg <= nargs)
     call parse_arg(iarg, positions_path, scenarios_path, out_dir, alpha95, alpha99)
     iarg = iarg + 1
  end do
  ! Version flag early exit
  if (has_flag('--version')) then
     write(*,'(A)') trim(APP_NAME)//' version '//trim(APP_VERSION)
     stop EXIT_SUCCESS
  end if
  if (len_trim(positions_path) == 0 .or. len_trim(scenarios_path) == 0) then
     call append_log(out_dir//'/'//'run.log', '['//run_id//'] missing input paths')
     stop EXIT_BAD_INPUT
  end if
  call system_clock(t_start, rate_clk)
  call read_positions(positions_path, trades, ntrades, rc); if (rc /= EXIT_SUCCESS) stop rc
  call read_scenarios(scenarios_path, ds, dr, nscen, rc); if (rc /= EXIT_SUCCESS) stop rc
  portfolio_pv = 0.0_real64
  do iarg=1,ntrades
     portfolio_pv = portfolio_pv + trades(iarg)%base_pv
  end do
  call compute_pnl(trades, ntrades, ds, dr, nscen, pnl, rc); if (rc /= EXIT_SUCCESS) stop rc
  call compute_var(pnl, nscen, alpha95, alpha99, var95, var99)

   ! Ensure we trim directory when constructing file paths to avoid embedded blanks
      ! Ensure output directory exists (portable shell call)
      call execute_command_line('mkdir -p ' // trim(out_dir))
      pv_path     = trim(out_dir)//'/pv.csv'
   pnl_path    = trim(out_dir)//'/pnl.bin'
   report_path = trim(out_dir)//'/report.json'
   log_path    = trim(out_dir)//'/run.log'
  call write_pv_csv(pv_path, trades, ntrades, rc); if (rc /= EXIT_SUCCESS) stop rc
  call write_pnl_bin(pnl_path, pnl, nscen, rc); if (rc /= EXIT_SUCCESS) stop rc

  compiler = 'gfortran'
  flags = '-O3 -fopenmp'
  git_commit = get_env_default('GIT_COMMIT','unknown')
  call system_clock(t_end)
  duration_ms = int( ( real(t_end - t_start, real64) / real(rate_clk, real64) ) * 1000.0_real64 )
  call write_report_json( &
     report_path, run_id, ntrades, nscen, portfolio_pv, var95, var99, &
     alpha95, alpha99, compiler, flags, git_commit, duration_ms, &
     'EQ_CALL, ZCB only', rc)
  if (rc /= EXIT_SUCCESS) stop rc
   call append_log(log_path, '['//run_id//'] completed OK duration_ms='//trim(int_to_str(duration_ms)))
  stop EXIT_SUCCESS
contains
   logical function has_flag(flag)
      character(len=*), intent(in) :: flag
      integer :: idx, n
      character(len=128) :: arg
      n = command_argument_count()
      has_flag = .false.
      do idx = 1, n
          call get_command_argument(idx, arg)
          if (trim(arg) == flag) then
               has_flag = .true.; return
          end if
      end do
   end function has_flag
  subroutine parse_arg(idx, positions_path, scenarios_path, out_dir, alpha95, alpha99)
    integer, intent(in) :: idx
    character(len=*), intent(inout) :: positions_path, scenarios_path, out_dir
    real(real64), intent(inout) :: alpha95, alpha99
    character(len=256) :: arg, next
    call get_command_argument(idx, arg)
    if (trim(arg) == '--positions') then
       call get_command_argument(idx+1, next); positions_path = trim(next)
    else if (trim(arg) == '--scenarios') then
       call get_command_argument(idx+1, next); scenarios_path = trim(next)
    else if (trim(arg) == '--out') then
       call get_command_argument(idx+1, next); out_dir = trim(next)
    else if (trim(arg) == '--alpha95') then
       call get_command_argument(idx+1, next); read(next,*) alpha95
    else if (trim(arg) == '--alpha99') then
       call get_command_argument(idx+1, next); read(next,*) alpha99
    end if
  end subroutine parse_arg

   subroutine timestamp_iso(ts)
      character(len=*), intent(out) :: ts
      integer :: values(8)
      call date_and_time(values=values)
      write(ts,'(I4.4,"-",I2.2,"-",I2.2,"T",I2.2,":",I2.2,":",I2.2)') &
             values(1), values(2), values(3), values(5), values(6), values(7)
   end subroutine timestamp_iso

  function get_env_default(name, default) result(val)
    character(len=*), intent(in) :: name, default
    character(len=256) :: val
    call get_environment_variable(name, val)
    if (len_trim(val) == 0) val = default
  end function get_env_default

  function int_to_str(i) result(s)
    integer(int64), intent(in) :: i
    character(len=32) :: s
    write(s,'(I0)') i
  end function int_to_str
end program bankday_batch
