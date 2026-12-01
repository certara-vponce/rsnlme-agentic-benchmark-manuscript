test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.015)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,8,))
    fixef(tvV = c(,70,))
    fixef(tvCl = c(,40,))
    fixef(tvTlag = c(0,0.4,))
    fixef(tvCMultStdev = c(,0.13,))
    ranef(block(nCl,nV) = c(0.05,0.00447214,0.04),diag(nKa,nTlag) = c(0.5,0.35))
}
