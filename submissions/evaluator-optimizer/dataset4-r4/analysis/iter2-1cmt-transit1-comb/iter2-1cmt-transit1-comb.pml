test(){
  Ktr = 2 / MeanDelayTime  # Savic (n+1)/MTT, n = 1 transit compartment
  deriv(Aa = -Ktr * Aa)
  deriv(Ad = Ktr * (Aa - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.02)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26.5, ))
  fixef(tvV = c(, 105, ))
  fixef(tvMeanDelayTime = c(, 0.5, ))
  fixef(tvCMultStdev = c(, 0.23, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.06, 0.4))
}
