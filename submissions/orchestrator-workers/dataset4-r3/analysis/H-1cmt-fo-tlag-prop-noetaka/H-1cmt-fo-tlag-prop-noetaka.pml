test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa)
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    fixef(tvKa = c(,4,))
    fixef(tvV = c(,105,))
    fixef(tvCl = c(,26,))
    fixef(tvTlag = c(0,0.3,))
    ranef(diag(nCl,nV,nTlag) = c(0.09,0.09,0.3))
}
