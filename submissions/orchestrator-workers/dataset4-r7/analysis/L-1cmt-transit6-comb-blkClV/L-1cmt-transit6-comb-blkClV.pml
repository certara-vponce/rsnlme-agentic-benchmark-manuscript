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
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.01)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 110, ))
  fixef(tvMeanDelayTime = c(, 0.6, ))
  fixef(tvCMultStdev = c(, 0.2, ))
  ranef(block(nCl, nV) = c(0.09, 0.009, 0.09), diag(nMeanDelayTime) = c(0.4))
}
