test(){
  Ktr = 6 / MeanDelayTime  # Savic (n+1)/MTT, n = 5 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(At4 = Ktr * (At3 - At4))
  deriv(Ad = Ktr * (At4 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.01777)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 25.275, ))
  fixef(tvV = c(, 91.203, ))
  fixef(tvCl2 = c(, 13.418, ))
  fixef(tvV2 = c(, 23.457, ))
  fixef(tvMeanDelayTime = c(, 0.5222, ))
  fixef(tvCMultStdev = c(, 0.1701, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.1057, 0.1233, 0.5232))
}
