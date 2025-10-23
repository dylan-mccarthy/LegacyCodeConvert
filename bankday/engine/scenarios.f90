module scenarios_mod
   use types
   implicit none
   private
   public :: read_scenarios
contains
  subroutine read_scenarios(path, ds, dr, nscen, rc)
    character(len=*), intent(in) :: path
    real(real64), allocatable, intent(out) :: ds(:), dr(:)
    integer(int64), intent(out) :: nscen
    integer, intent(out) :: rc
    character(len=512) :: line
   integer :: ios, unit, count, i
   logical :: exists
    character(len=32) :: sid
    real(real64) :: vds, vdr
    rc = EXIT_SUCCESS
    nscen = 0_int64
    count = 0
   inquire(file=path, exist=exists)
   if (.not. exists) then
       rc = EXIT_BAD_INPUT; return
    end if
    open(newunit=unit, file=path, status='old', action='read', iostat=ios)
    if (ios /= 0) then
       rc = EXIT_BAD_INPUT; return
    end if
    read(unit,'(A)',iostat=ios) line
    if (ios /= 0) then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    if (trim(line) /= 'scenario_id,dS,dr') then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    ! First pass to count
    do
       read(unit,'(A)',iostat=ios) line
       if (ios /= 0) exit
       if (len_trim(line) == 0) cycle
       count = count + 1
    end do
    if (count == 0) then
       rc = EXIT_PARSE_ERROR; close(unit); return
    end if
    rewind(unit)
    read(unit,'(A)') line  ! header again
    allocate(ds(count), dr(count))
    i = 0
    do
       read(unit,'(A)',iostat=ios) line
       if (ios /= 0) exit
       if (len_trim(line) == 0) cycle
       i = i + 1
       read(line,*,iostat=ios) sid, vds, vdr
       if (ios /= 0) then
          rc = EXIT_PARSE_ERROR; exit
       end if
       ds(i) = vds
       dr(i) = vdr
    end do
    nscen = i
    if (nscen /= count .and. rc == EXIT_SUCCESS) then
       rc = EXIT_PARSE_ERROR
    end if
    close(unit)
  end subroutine read_scenarios
end module scenarios_mod
