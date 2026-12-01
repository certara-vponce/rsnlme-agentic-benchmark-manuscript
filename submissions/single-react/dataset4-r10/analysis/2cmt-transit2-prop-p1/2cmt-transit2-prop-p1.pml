test(){
  Ktr = 3 / MeanDelayTime  # Savic (n+1)/MTT, n = 2 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(Ad = Ktr * (At1 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.2)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 15, ))
  fixef(tvV = c(, 120, ))
  fixef(tvCl2 = c(, 30, ))
  fixef(tvV2 = c(, 15, ))
  fixef(tvMeanDelayTime = c(, 1.2, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.3, 0.03, 0.15))
}
