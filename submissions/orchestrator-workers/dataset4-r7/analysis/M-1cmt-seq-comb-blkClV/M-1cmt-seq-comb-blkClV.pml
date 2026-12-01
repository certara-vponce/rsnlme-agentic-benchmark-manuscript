test(){
  deriv(Aa = -Ka * Aa)
  dosepoint(Aa, duration = DurZero)
  deriv(A1 = Ka * Aa - Cl * C)
  C = A1 / V
  error(CEps = 0.01)
  observe(CObs = C + CEps * sqrt(1 + C^2 * (CMultStdev / sigma())^2))
  stparm(Cl = tvCl * exp(nCl))
  stparm(V = tvV * exp(nV))
  stparm(Ka = tvKa * exp(nKa))
  stparm(DurZero = tvDurZero * exp(nDurZero))
  stparm(CMultStdev = tvCMultStdev)
  fixef(tvCl = c(, 26, ))
  fixef(tvV = c(, 110, ))
  fixef(tvKa = c(, 3, ))
  fixef(tvDurZero = c(, 0.5, ))
  fixef(tvCMultStdev = c(, 0.2, ))
  ranef(block(nCl, nV) = c(0.09, 0.009, 0.09), diag(nKa, nDurZero) = c(0.4, 0.3))
}
