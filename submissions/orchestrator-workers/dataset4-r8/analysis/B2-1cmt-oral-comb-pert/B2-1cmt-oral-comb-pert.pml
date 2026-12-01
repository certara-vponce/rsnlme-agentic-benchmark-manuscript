test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.03)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1.2,))
    fixef(tvV = c(,200,))
    fixef(tvCl = c(,50,))
    fixef(tvCMultStdev = c(,0.1,))
    ranef(diag(nCl,nV,nKa) = c(0.4,0.3,0.25))
}
