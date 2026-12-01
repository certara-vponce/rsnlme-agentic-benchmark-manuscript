test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvV = c(,15,))
    fixef(tvCl = c(,5,))
    fixef(tvCMultStdev = c(,0.1,))
    ranef(diag(nCl,nV) = c(0.1,0.4))
}
