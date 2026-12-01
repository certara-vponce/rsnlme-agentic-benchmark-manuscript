test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.002)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 0.21, ))
  fixef(tvVmax = c(0, 0.04, ))
  fixef(tvKm = c(0, 0.22, ))
  fixef(tvV = c(, 3, ))
  fixef(tvCMultStdev = c(, 0.26, ))
  ranef(diag(nCl, nV) = c(0.08, 0.075))
}
