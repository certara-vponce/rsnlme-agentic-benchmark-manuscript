test(){
    dosepoint(Aa)
    C = A1 / V
    deriv(Aa =  -  Ka * Aa)
    deriv(A1 =  Ka * Aa  -  Vmax * C / (Km +C))
    error(CEps=0.0136)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,2.7,))
    fixef(tvV = c(,105,))
    fixef(tvKm = c(0,2,))
    fixef(tvVmax = c(0,52,))
    fixef(tvCMultStdev = c(,0.249,))
    ranef(diag(nVmax,nV,nKa) = c(0.092,0.066,1.04))
}
