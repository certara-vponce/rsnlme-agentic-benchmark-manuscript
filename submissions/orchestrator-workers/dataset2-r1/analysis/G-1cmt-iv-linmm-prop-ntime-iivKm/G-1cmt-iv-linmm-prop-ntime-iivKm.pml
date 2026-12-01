test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.21)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm * exp(nKm))
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.22, ))
  fixef(tvVmax = c(0, 0.02, ))
  fixef(tvKm = c(0, 0.11, ))
  fixef(tvV = c(, 2.9, ))
  ranef(diag(nCl, nV, nKm) = c(0.08, 0.08, 0.1))
}
