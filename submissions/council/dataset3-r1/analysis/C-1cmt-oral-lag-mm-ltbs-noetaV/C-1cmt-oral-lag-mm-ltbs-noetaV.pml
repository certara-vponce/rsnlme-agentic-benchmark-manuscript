test(){
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    deriv(Aa =  -  Ka * Aa)
    deriv(A1 =  Ka * Aa  -  Vmax * C / (Km +C))
    error(CEps=0.6)
    observe(CObs=C * exp( CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV)
    stparm(Km = tvKm)
    stparm(Vmax = tvVmax * exp(nVmax))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,2,))
    fixef(tvV = c(,65,))
    fixef(tvKm = c(0,7.6,))
    fixef(tvVmax = c(0,180,))
    fixef(tvTlag = c(0,0.4,))
    ranef(diag(nVmax,nKa) = c(0.07,0.25))
}
