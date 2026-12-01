test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.01)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,180,))
    fixef(tvCl = c(,15,))
    fixef(tvTlag = c(0,0.4,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(diag(nCl,nV,nKa,nTlag) = c(0.27,0.27,0.13,0.1))
}
