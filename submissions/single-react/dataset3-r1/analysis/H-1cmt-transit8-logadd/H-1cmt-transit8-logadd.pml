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
  error(CEps = 0.35)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 15.6, ))
  fixef(tvV = c(, 58.9, ))
  fixef(tvMeanDelayTime = c(, 1.25, ))
  ranef(diag(nCl, nMeanDelayTime) = c(0.09, 0.15))
}
