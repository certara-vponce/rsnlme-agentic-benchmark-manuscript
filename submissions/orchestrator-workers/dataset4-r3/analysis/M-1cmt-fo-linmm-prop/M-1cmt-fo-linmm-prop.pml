test(){
  deriv(Aa = -Ka * Aa)
  dosepoint(Aa)
  deriv(A1 = Ka * Aa - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.25)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(Ka = tvKa * exp(nKa))
  fixef(tvCl = c(, 15, ))
  fixef(tvVmax = c(0, 5.4, ))
  fixef(tvKm = c(0, 0.45, ))
  fixef(tvV = c(, 100, ))
  fixef(tvKa = c(, 2.7, ))
  ranef(diag(nCl, nV, nKa) = c(0.09, 0.065, 1))
}
