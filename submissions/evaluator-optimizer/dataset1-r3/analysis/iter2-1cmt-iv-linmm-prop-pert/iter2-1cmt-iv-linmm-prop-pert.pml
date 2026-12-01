test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.21)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 3, ))
  fixef(tvVmax = c(0, 20, ))
  fixef(tvKm = c(0, 10, ))
  fixef(tvV = c(, 60, ))
  ranef(diag(nCl, nV) = c(0.3, 0.3))
}
