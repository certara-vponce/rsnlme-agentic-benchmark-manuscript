test(){
    dosepoint(A1)
    C = A1 / V
    deriv(A1 =  -  Vmax * C / (Km +C))
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    fixef(tvV = c(,15,))
    fixef(tvKm = c(0,14,))
    fixef(tvVmax = c(0,44,))
    ranef(diag(nV,nVmax) = c(0.36,0.36))
}
