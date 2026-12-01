test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,2.7,))
    fixef(tvV = c(,110,))
    fixef(tvCl = c(,26,))
    fixef(tvTlag = c(0,0.25,))
    ranef(diag(nCl,nV,nKa) = c(0.09,0.09,0.25))
}
