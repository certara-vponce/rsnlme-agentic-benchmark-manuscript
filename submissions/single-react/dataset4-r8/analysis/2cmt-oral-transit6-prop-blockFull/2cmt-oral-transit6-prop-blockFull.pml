test(){
  Ktr = 7 / MeanDelayTime  # Savic (n+1)/MTT, n = 6 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(At4 = Ktr * (At3 - At4))
  deriv(At5 = Ktr * (At4 - At5))
  deriv(Ad = Ktr * (At5 - Ad))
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
  fixef(tvV = c(, 80, ))
  fixef(tvCl2 = c(, 12, ))
  fixef(tvV2 = c(, 30, ))
  fixef(tvMeanDelayTime = c(, 0.5, ))
  ranef(block(nCl, nV, nMeanDelayTime) = c(0.09, 0.009, 0.09, 0.015, 0.015, 0.25))
}
