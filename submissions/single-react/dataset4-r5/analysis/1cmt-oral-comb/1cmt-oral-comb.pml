test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.02)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,2.7,))
    fixef(tvV = c(,105,))
    fixef(tvCl = c(,26,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(diag(nCl,nV,nKa) = c(0.09,0.09,0.25))
}
