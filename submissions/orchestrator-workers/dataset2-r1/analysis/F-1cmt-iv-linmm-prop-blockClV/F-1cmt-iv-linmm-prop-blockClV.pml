test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.25)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.21, ))
  fixef(tvVmax = c(0, 0.036, ))
  fixef(tvKm = c(0, 0.21, ))
  fixef(tvV = c(, 2.95, ))
  ranef(block(nCl, nV) = c(0.08, 0.00748331, 0.07))
}
