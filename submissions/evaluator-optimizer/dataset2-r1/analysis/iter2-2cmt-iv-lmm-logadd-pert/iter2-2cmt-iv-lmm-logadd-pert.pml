test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C) - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.25)
  observe(CObs = C * exp(CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  fixef(tvCl = c(, 0.2, ))
  fixef(tvVmax = c(0, 0.08, ))
  fixef(tvKm = c(0, 0.5, ))
  fixef(tvV = c(, 2.6, ))
  fixef(tvCl2 = c(, 0.2, ))
  fixef(tvV2 = c(, 0.8, ))
  ranef(diag(nCl, nV) = c(0.3, 0.3))
}
