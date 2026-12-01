test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.03)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,3,))
    fixef(tvV = c(,140,))
    fixef(tvCl = c(,20,))
    fixef(tvTlag = c(0,0.15,))
    fixef(tvCMultStdev = c(,0.15,))
    ranef(diag(nCl,nV,nKa) = c(0.1,0.1,1))
}
