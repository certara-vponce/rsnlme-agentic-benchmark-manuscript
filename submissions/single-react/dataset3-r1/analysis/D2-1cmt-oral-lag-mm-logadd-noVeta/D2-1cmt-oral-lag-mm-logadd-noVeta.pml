test(){
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    deriv(Aa =  -  Ka * Aa)
    deriv(A1 =  Ka * Aa  -  Vmax * C / (Km +C))
    error(CEps=0.5)
    observe(CObs=C * exp( CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV)
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,2.5,))
    fixef(tvV = c(,65,))
    fixef(tvKm = c(0,4,))
    fixef(tvVmax = c(0,120,))
    fixef(tvTlag = c(0,0.35,))
    ranef(diag(nVmax,nKa) = c(0.15,0.8))
}
