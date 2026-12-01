test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.05)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvV = c(,30,))
    fixef(tvCl = c(,2.5,))
    fixef(tvCMultStdev = c(,0.15,))
    ranef(diag(nCl,nV) = c(0.15,0.09))
}
