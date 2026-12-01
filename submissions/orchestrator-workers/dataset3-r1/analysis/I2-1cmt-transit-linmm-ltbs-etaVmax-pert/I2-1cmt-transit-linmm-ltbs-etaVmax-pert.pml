test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.3)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 7, ))
  fixef(tvVmax = c(0, 10, ))
  fixef(tvKm = c(0, 1, ))
  fixef(tvV = c(, 120, ))
  fixef(tvMeanDelayTime = c(, 2, ))
  ranef(diag(nCl, nMeanDelayTime, nVmax) = c(0.3, 0.06, 0.4))
}
