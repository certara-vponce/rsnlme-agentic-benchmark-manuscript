test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.5)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.3, ))
  fixef(tvVmax = c(0, 0.15, ))
  fixef(tvKm = c(0, 2, ))
  fixef(tvV = c(, 1.5, ))
  ranef(diag(nCl, nV) = c(0.8, 0.02))
}
