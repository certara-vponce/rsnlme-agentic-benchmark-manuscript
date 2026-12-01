test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.2)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.15, ))
  fixef(tvVmax = c(0, 0.25, ))
  fixef(tvKm = c(0, 1, ))
  fixef(tvV = c(, 3, ))
  ranef(diag(nCl, nV) = c(0.3, 0.2))
}
