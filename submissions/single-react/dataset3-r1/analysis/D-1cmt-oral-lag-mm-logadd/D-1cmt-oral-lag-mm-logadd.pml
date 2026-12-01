test(){
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    deriv(Aa =  -  Ka * Aa)
    deriv(A1 =  Ka * Aa  -  Vmax * C / (Km +C))
    error(CEps=0.35)
    observe(CObs=C * exp( CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,60,))
    fixef(tvKm = c(0,5,))
    fixef(tvVmax = c(0,100,))
    fixef(tvTlag = c(0,0.4,))
    ranef(diag(nVmax,nV,nKa) = c(0.09,0.09,0.25))
}
