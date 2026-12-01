test(){
    dosepoint(A1)
    C = A1 / V
    deriv(A1 =  -  Vmax * C / (Km +C))
    error(CEps=0.02)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvV = c(,30,))
    fixef(tvKm = c(0,3.5,))
    fixef(tvVmax = c(0,10,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(diag(nVmax,nV) = c(0.09,0.09))
}
