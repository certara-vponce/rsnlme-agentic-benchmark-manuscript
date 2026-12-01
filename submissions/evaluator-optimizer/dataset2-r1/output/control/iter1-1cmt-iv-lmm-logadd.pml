test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.17)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.18, ))
  fixef(tvVmax = c(0, 0.1, ))
  fixef(tvKm = c(0, 0.5, ))
  fixef(tvV = c(, 3, ))
  ranef(diag(nCl, nV) = c(0.15, 0.08))
}
