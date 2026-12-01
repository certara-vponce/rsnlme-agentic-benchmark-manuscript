test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.0193)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvKa = c(,4.925,))
    fixef(tvV = c(,104.35,))
    fixef(tvCl = c(,26.92,))
    fixef(tvTlag = c(0,0.3374,))
    fixef(tvCMultStdev = c(,0.148,))
    ranef(block(nCl,nV) = c(0.0986,0.00861088,0.0752),diag(nKa,nTlag) = c(1.537,0.691))
}
