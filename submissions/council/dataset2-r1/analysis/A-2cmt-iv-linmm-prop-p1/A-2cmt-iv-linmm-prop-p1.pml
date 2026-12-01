test(){
  dosepoint(A1)
  deriv(A1 = -Cl * C - Vmax * C / (Km + C) - Cl2 * (C - C2))
  deriv(A2 = Cl2 * (C - C2))
  C = A1 / V
  C2 = A2 / V2
  error(CEps = 0.4)
  observe(CObs = C * (1 + CEps))
  stparm(Cl = tvCl * exp(nCl))
  stparm(Vmax = tvVmax * exp(nVmax))
  stparm(Km = tvKm)
  stparm(V = tvV * exp(nV))
  stparm(Cl2 = tvCl2)
  stparm(V2 = tvV2)
  fixef(tvCl = c(, 0.1, ))
  fixef(tvVmax = c(0, 0.1, ))
  fixef(tvKm = c(0, 0.5, ))
  fixef(tvV = c(, 4, ))
  fixef(tvCl2 = c(, 0.2, ))
  fixef(tvV2 = c(, 2, ))
  ranef(diag(nCl, nV, nVmax) = c(0.36, 0.36, 0.36))
}
