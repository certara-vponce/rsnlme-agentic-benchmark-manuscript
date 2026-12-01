test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.02)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,200,))
    fixef(tvCl = c(,15,))
    fixef(tvTlag = c(0,0.1,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(block(nCl,nV) = c(0.36,0.036,0.36),diag(nKa) = c(4))
}
