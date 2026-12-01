test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.02)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,2,))
    fixef(tvV = c(,110,))
    fixef(tvCl = c(,26,))
    fixef(tvTlag = c(0,0.2,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(block(nCl,nV) = c(0.15,0.015,0.15),diag(nKa) = c(0.3))
}
