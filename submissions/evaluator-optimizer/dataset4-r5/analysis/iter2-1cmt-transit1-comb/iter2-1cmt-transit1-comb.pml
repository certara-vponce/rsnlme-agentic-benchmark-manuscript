test(){
  Ktr = 2 / MeanDelayTime  # Savic (n+1)/MTT, n = 1 transit compartment
  deriv(Aa = -Ktr * Aa)
  deriv(Ad = Ktr * (Aa - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.014)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 100, ))
  fixef(tvMeanDelayTime = c(, 0.6, ))
  fixef(tvCMultStdev = c(, 0.22, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.07, 0.3))
}
