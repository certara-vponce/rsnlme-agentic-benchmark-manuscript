test(){
  deriv(Aa = -Ka * Aa)
  dosepoint(Aa)
  deriv(A1 = Ka * Aa - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.57)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV)
  stparm(Ka = tvKa * exp(nKa))
  fixef(tvCl = c(, 13.5, ))
  fixef(tvVmax = c(0, 4, ))
  fixef(tvKm = c(0, 0.39, ))
  fixef(tvV = c(, 67, ))
  fixef(tvKa = c(, 1.5, ))
  ranef(diag(nCl, nKa) = c(0.09, 0.3))
}
