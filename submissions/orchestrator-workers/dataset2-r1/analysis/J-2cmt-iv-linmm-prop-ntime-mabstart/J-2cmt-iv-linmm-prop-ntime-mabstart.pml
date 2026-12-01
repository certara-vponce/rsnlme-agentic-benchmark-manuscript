test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C) - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.21)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax)
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  fixef(tvCl = c(, 0.2, ))
  fixef(tvVmax = c(0, 0.02, ))
  fixef(tvKm = c(0, 0.11, ))
  fixef(tvV = c(, 2.8, ))
  fixef(tvCl2 = c(, 0.5, ))
  fixef(tvV2 = c(, 2.5, ))
  ranef(diag(nCl, nV) = c(0.073, 0.075))
}
