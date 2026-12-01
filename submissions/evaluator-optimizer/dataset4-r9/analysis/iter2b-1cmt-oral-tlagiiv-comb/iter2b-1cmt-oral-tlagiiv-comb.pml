test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.02)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,3,))
    fixef(tvV = c(,105,))
    fixef(tvCl = c(,26.5,))
    fixef(tvTlag = c(0,0.2,))
    fixef(tvCMultStdev = c(,0.23,))
    ranef(diag(nCl,nV,nKa,nTlag) = c(0.09,0.06,0.5,0.3))
}
