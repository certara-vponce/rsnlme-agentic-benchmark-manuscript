test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C)
  C = A1 / V
  error(CEps = 0.6)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 14.6, ))
  fixef(tvV = c(, 53, ))
  fixef(tvMeanDelayTime = c(, 1.5, ))
  ranef(diag(nCl, nMeanDelayTime) = c(0.09, 0.1))
}
