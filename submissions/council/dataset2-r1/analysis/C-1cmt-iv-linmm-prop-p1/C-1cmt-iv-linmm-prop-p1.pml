test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.4)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.1, ))
  fixef(tvVmax = c(0, 0.1, ))
  fixef(tvKm = c(0, 0.5, ))
  fixef(tvV = c(, 4, ))
  ranef(diag(nCl, nV, nVmax) = c(0.36, 0.36, 0.36))
}
