test(){
  Ktr = 4 / MeanDelayTime  # Savic (n+1)/MTT, n = 3 transit compartments
  deriv(Aa = -Ktr * Aa)
  deriv(At1 = Ktr * (Aa - At1))
  deriv(At2 = Ktr * (At1 - At2))
  deriv(Ad = Ktr * (At2 - Ad))
  dosepoint(Aa)
  deriv(A1 = Ktr * Ad - Cl * C - Vmax * C / (Km + C) - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.57)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV)
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))
  fixef(tvCl = c(, 13.5, ))
  fixef(tvVmax = c(0, 4, ))
  fixef(tvKm = c(0, 0.39, ))
  fixef(tvV = c(, 55, ))
  fixef(tvCl2 = c(, 5, ))
  fixef(tvV2 = c(, 20, ))
  fixef(tvMeanDelayTime = c(, 0.98, ))
  ranef(diag(nCl, nMeanDelayTime) = c(0.09, 0.27))
}
