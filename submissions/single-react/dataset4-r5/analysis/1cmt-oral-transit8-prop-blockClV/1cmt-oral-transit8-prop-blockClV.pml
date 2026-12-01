test(){
  Ktr = 9 / MeanDelayTime  # Savic (n+1)/MTT, n = 8 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(At3 = Ktr * (At2 - At3))
  deriv(At4 = Ktr * (At3 - At4))
  deriv(At5 = Ktr * (At4 - At5))
  deriv(At6 = Ktr * (At5 - At6))
  deriv(At7 = Ktr * (At6 - At7))
  deriv(Ad = Ktr * (At7 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.2)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 107, ))
  fixef(tvMeanDelayTime = c(, 0.5, ))
  ranef(block(nCl, nV) = c(0.1, 0.01, 0.1), diag(nMeanDelayTime) = c(0.45))
}
