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
  error(CEps = 0.0147)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 91, ))
  fixef(tvCl2 = c(, 14.1, ))
  fixef(tvV2 = c(, 22, ))
  fixef(tvMeanDelayTime = c(, 0.56, ))
  fixef(tvCMultStdev = c(, 0.186, ))
  ranef(block(nCl, nV) = c(0.1, 0.0109545, 0.12), diag(nMeanDelayTime) = c(0.47))
}
