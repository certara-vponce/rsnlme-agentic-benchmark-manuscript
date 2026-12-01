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
  error(CEps = 0.013)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 32.5, ))
  fixef(tvV = c(, 110, ))
  fixef(tvCl2 = c(, 14.3, ))
  fixef(tvV2 = c(, 39, ))
  fixef(tvMeanDelayTime = c(, 0.78, ))
  fixef(tvCMultStdev = c(, 0.22, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.15, 0.15, 0.25))
}
