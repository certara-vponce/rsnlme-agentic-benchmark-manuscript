test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.04)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,0.75,))
    fixef(tvV = c(,60,))
    fixef(tvCl = c(,50,))
    fixef(tvCMultStdev = c(,0.35,))
    ranef(diag(nCl,nV,nKa) = c(0.4,0.4,1.5))
}
