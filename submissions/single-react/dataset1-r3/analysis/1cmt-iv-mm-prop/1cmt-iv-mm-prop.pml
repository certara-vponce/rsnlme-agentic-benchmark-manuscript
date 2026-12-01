test(){
    dosepoint(A1)
    C = A1 / V
    deriv(A1 =  -  Vmax * C / (Km +C))
    error(CEps=0.15)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    fixef(tvV = c(,25,))
    fixef(tvKm = c(0,14,))
    fixef(tvVmax = c(0,40,))
    ranef(diag(nVmax,nV) = c(0.1,0.1))
}
