test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.6)
  observe(CObs = C * exp(CEps))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvVmax = c(0, 157, ))
  fixef(tvKm = c(0, 6.3, ))
  fixef(tvV = c(, 70, ))
  fixef(tvMeanDelayTime = c(, 1.5, ))
  ranef(diag(nVmax, nMeanDelayTime) = c(0.07, 0.1))
}
