test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.015)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,3,))
    fixef(tvV = c(,105,))
    fixef(tvCl = c(,26,))
    fixef(tvCMultStdev = c(,0.23,))
    ranef(diag(nCl,nV,nKa) = c(0.1,0.07,0.8))
}
