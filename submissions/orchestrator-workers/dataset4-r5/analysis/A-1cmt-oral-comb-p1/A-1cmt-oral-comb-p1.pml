test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.05)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1,))
    fixef(tvV = c(,70,))
    fixef(tvCl = c(,55,))
    fixef(tvCMultStdev = c(,0.35,))
    ranef(diag(nCl,nV,nKa) = c(0.36,0.3,1.5))
}
