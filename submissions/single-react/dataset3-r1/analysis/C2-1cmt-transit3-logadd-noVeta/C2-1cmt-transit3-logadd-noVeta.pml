test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.5)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 20, ))
  fixef(tvV = c(, 45, ))
  fixef(tvMeanDelayTime = c(, 2, ))
  ranef(diag(nCl, nMeanDelayTime) = c(0.2, 0.15))
}
