test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.0156)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,2.9,))
    fixef(tvV = c(,108,))
    fixef(tvCl = c(,26,))
    fixef(tvTlag = c(0,0.33,))
    fixef(tvCMultStdev = c(,0.13,))
    ranef(block(nCl,nV) = c(0.1,0.0104881,0.11),diag(nKa,nTlag) = c(0.98,0.71))
}
