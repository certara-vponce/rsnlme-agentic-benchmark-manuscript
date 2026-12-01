test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.0134)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvVmax = c(0, 13, ))
  fixef(tvKm = c(0, 0.5, ))
  fixef(tvV = c(, 107, ))
  fixef(tvMeanDelayTime = c(, 0.47, ))
  fixef(tvCMultStdev = c(, 0.21, ))
  ranef(diag(nVmax, nV, nMeanDelayTime) = c(0.09, 0.075, 0.65))
}
