test(){
  Ktr = 6 / MeanDelayTime  # Savic (n+1)/MTT, n = 5 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(At4 = Ktr * (At3 - At4))
  deriv(Ad = Ktr * (At4 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.5)
  observe(CObs = C * exp(CEps))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvVmax = c(0, 500, ))
  fixef(tvKm = c(0, 30, ))
  fixef(tvV = c(, 55, ))
  fixef(tvMeanDelayTime = c(, 1.5, ))
  ranef(diag(nVmax, nV, nMeanDelayTime) = c(0.09, 0.09, 0.25))
}
