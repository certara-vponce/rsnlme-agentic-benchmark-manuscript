test(){
  Ktr = 5 / MeanDelayTime  # Savic (n+1)/MTT, n = 4 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(Ad = Ktr * (At3 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.016)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26.5, ))
  fixef(tvV = c(, 107, ))
  fixef(tvMeanDelayTime = c(, 0.5, ))
  fixef(tvCMultStdev = c(, 0.19, ))
  ranef(block(nCl, nV) = c(0.095, 0.0089861, 0.085), diag(nMeanDelayTime) = c(0.56))
}
