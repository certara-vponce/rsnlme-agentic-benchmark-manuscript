test(){
    dosepoint(A1)
    C = A1 / V
    deriv(A1 =  -  Vmax * C / (Km +C))
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    fixef(tvV = c(,30,))
    fixef(tvKm = c(0,3.5,))
    fixef(tvVmax = c(0,10,))
    ranef(diag(nVmax,nV) = c(0.09,0.09))
}
