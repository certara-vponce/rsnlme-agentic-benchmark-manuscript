test(){
  Ktr = 2 / MeanDelayTime  # Savic (n+1)/MTT, n = 1 transit compartment
  deriv(Aa = -Ktr * Aa)
  deriv(Ad = Ktr * (Aa - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.2)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 105, ))
  fixef(tvMeanDelayTime = c(, 0.7, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.09, 0.25))
}
