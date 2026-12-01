test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Cl2 * (C - C2) - Cl3 * (C - C3))
  deriv(A2 = Cl2 * (C - C2))
  deriv(A3 = Cl3 * (C - C3))
  C = A1 / V
  C2 = A2 / V2
  C3 = A3 / V3
  error(CEps = 0.02)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(Cl3 = tvCl3)
  stparm(V3 = tvV3)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 25, ))
  fixef(tvV = c(, 80, ))
  fixef(tvCl2 = c(, 17, ))
  fixef(tvV2 = c(, 25, ))
  fixef(tvCl3 = c(, 2, ))
  fixef(tvV3 = c(, 40, ))
  fixef(tvMeanDelayTime = c(, 0.57, ))
  fixef(tvCMultStdev = c(, 0.2, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.1, 0.12, 0.45))
}
