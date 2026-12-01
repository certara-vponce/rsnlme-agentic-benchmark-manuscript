test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.4)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm * exp(nKm))
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.4, ))
  fixef(tvVmax = c(0, 0.05, ))
  fixef(tvKm = c(0, 0.03, ))
  fixef(tvV = c(, 6, ))
  ranef(diag(nCl, nV, nKm) = c(0.3, 0.3, 0.4))
}
