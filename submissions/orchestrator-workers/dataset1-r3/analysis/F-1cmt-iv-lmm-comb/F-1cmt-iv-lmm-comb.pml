test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C))
  C = A1 / V
  error(CEps = 0.05)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 1.5, ))
  fixef(tvVmax = c(0, 10, ))
  fixef(tvKm = c(0, 3.5, ))
  fixef(tvV = c(, 31, ))
  fixef(tvCMultStdev = c(, 0.2, ))
  ranef(diag(nCl, nV) = c(0.09, 0.04))
}
