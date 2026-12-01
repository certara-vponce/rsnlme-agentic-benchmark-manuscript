test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.15)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 1.5, ))
  fixef(tvVmax = c(0, 5, ))
  fixef(tvKm = c(0, 3.4, ))
  fixef(tvV = c(, 25, ))
  ranef(diag(nCl, nV) = c(0.15, 0.1))
}
