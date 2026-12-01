test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.1)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 13, ))
  fixef(tvV = c(, 200, ))
  fixef(tvMeanDelayTime = c(, 1.2, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.36, 0.02, 1.5))
}
