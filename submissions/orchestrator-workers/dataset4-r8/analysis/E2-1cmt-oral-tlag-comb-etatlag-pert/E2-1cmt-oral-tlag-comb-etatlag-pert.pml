test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.03)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,200,))
    fixef(tvCl = c(,14,))
    fixef(tvTlag = c(0,0.15,))
    fixef(tvCMultStdev = c(,0.1,))
    ranef(diag(nCl,nV,nKa,nTlag) = c(0.35,0.25,0.4,0.15))
}
