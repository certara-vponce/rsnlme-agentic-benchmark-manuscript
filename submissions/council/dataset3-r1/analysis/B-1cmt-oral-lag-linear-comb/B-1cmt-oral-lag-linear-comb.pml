test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.005)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,55,))
    fixef(tvCl = c(,14,))
    fixef(tvTlag = c(0,0.4,))
    fixef(tvCMultStdev = c(,0.3,))
    ranef(diag(nCl,nV,nKa) = c(0.09,0.09,0.25))
}
