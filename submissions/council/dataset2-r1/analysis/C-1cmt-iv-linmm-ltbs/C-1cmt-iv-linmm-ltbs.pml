test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.2)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  fixef(tvCl = c(, 0.16, ))
  fixef(tvVmax = c(0, 0.22, ))
  fixef(tvKm = c(0, 1, ))
  fixef(tvV = c(, 2.5, ))
  ranef(diag(nCl, nV, nVmax) = c(0.09, 0.09, 0.09))
}
