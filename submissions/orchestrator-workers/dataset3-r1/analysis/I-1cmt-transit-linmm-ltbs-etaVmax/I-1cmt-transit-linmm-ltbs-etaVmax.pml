test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.57)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 13.5, ))
  fixef(tvVmax = c(0, 4.04, ))
  fixef(tvKm = c(0, 0.39, ))
  fixef(tvV = c(, 67.5, ))
  fixef(tvMeanDelayTime = c(, 0.98, ))
  ranef(diag(nCl, nMeanDelayTime, nVmax) = c(0.09, 0.27, 0.1))
}
