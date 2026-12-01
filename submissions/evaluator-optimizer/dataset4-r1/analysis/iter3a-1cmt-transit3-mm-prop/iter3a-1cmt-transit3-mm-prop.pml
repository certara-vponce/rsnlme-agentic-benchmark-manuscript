test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.211)
  observe(CObs = C * (1 + CEps))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvVmax = c(0, 52, ))
  fixef(tvKm = c(0, 2, ))
  fixef(tvV = c(, 107, ))
  fixef(tvMeanDelayTime = c(, 0.47, ))
  ranef(diag(nVmax, nV, nMeanDelayTime) = c(0.09, 0.074, 0.65))
}
