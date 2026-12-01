test(){
  deriv(Aa = -Ka * Aa)
  dosepoint(Aa)
  deriv(A1 = Ka * Aa - Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.3)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(Ka = tvKa * exp(nKa))
  fixef(tvCl = c(, 25, ))
  fixef(tvVmax = c(0, 2, ))
  fixef(tvKm = c(0, 1.5, ))
  fixef(tvV = c(, 160, ))
  fixef(tvKa = c(, 1.3, ))
  ranef(diag(nCl, nV, nKa) = c(0.36, 0.26, 0.25))
}
