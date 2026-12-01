test(){
  Ktr = 5 / MeanDelayTime  # Savic (n+1)/MTT, n = 4 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(Ad = Ktr * (At3 - Ad))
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
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 60, ))
  fixef(tvCl2 = c(, 10, ))
  fixef(tvV2 = c(, 60, ))
  fixef(tvMeanDelayTime = c(, 0.6, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.09, 0.5))
}
