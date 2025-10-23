module pricing
  use types
  implicit none
  private
  public :: norm_cdf, black_scholes_call, zcb_price
contains

  pure function norm_cdf(x) result(cdf)
    real(real64), intent(in) :: x
    real(real64) :: cdf
    ! Abramowitz & Stegun approximation for Phi(x)
    real(real64) :: t, b1, b2, b3, b4, b5, p
    p = 0.2316419_real64
    b1 = 0.319381530_real64
    b2 = -0.356563782_real64
    b3 = 1.781477937_real64
    b4 = -1.821255978_real64
    b5 = 1.330274429_real64
    if (x >= 0.0_real64) then
       t = 1.0_real64/(1.0_real64 + p*x)
       cdf = 1.0_real64 - exp(-0.5_real64*x*x)/sqrt(2.0_real64*acos(-1.0_real64)) * &
              (b1*t + b2*t**2 + b3*t**3 + b4*t**4 + b5*t**5)
    else
       cdf = 1.0_real64 - norm_cdf(-x)
    end if
  end function norm_cdf

  pure function black_scholes_call(spot, strike, rate, vol, tenor) result(price)
    real(real64), intent(in) :: spot, strike, rate, vol, tenor
    real(real64) :: price
    real(real64) :: d1, d2
    if (spot <= 0.0_real64 .or. strike <= 0.0_real64 .or. vol <= 0.0_real64 .or. tenor <= 0.0_real64) then
       price = 0.0_real64
       return
    end if
    d1 = (log(spot/strike) + (rate + 0.5_real64*vol*vol)*tenor)/(vol*sqrt(tenor))
    d2 = d1 - vol*sqrt(tenor)
    price = spot*norm_cdf(d1) - strike*exp(-rate*tenor)*norm_cdf(d2)
  end function black_scholes_call

  pure function zcb_price(notional, rate, tenor) result(price)
    real(real64), intent(in) :: notional, rate, tenor
    real(real64) :: price
    price = notional * exp(-rate*tenor)
  end function zcb_price

end module pricing
