test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.01)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,3,))
    fixef(tvV = c(,110,))
    fixef(tvCl = c(,26,))
    fixef(tvTlag = c(0,0.25,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(block(nCl,nV) = c(0.09,0.009,0.09),diag(nKa,nTlag) = c(0.4,0.3))
}
