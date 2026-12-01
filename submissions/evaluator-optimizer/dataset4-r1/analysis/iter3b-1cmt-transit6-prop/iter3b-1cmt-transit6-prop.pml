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
  error(CEps = 0.211)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 26.4, ))
  fixef(tvV = c(, 107, ))
  fixef(tvMeanDelayTime = c(, 0.55, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.074, 0.65))
}
