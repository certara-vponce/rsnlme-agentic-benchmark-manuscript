test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.2)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 13, ))
  fixef(tvVmax = c(0, 6, ))
  fixef(tvKm = c(0, 0.45, ))
  fixef(tvV = c(, 110, ))
  fixef(tvMeanDelayTime = c(, 0.8, ))
  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.09, 0.5))
}
