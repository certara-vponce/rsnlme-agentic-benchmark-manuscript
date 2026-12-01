test(){
  Ktr = 3 / MeanDelayTime  # Savic (n+1)/MTT, n = 2 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(Ad = Ktr * (At1 - Ad))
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
  fixef(tvMeanDelayTime = c(, 0.6, ))
  ranef(block(nCl, nV) = c(0.09, 0.009, 0.09), diag(nMeanDelayTime) = c(0.25))
}
