test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.01)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,5,))
    fixef(tvV = c(,66,))
    fixef(tvCl = c(,45,))
    fixef(tvTlag = c(0,0.1,))
    fixef(tvCMultStdev = c(,0.15,))
    ranef(diag(nCl,nV,nKa) = c(0.3,0.3,1.2))
}
