test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.015)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,3.8,))
    fixef(tvV = c(,125,))
    fixef(tvCl = c(,21,))
    fixef(tvTlag = c(0,0.17,))
    fixef(tvCMultStdev = c(,0.25,))
    ranef(diag(nCl,nV,nKa) = c(0.12,0.08,1.5))
}
