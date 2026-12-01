test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa)
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    fixef(tvKa = c(,2,))
    fixef(tvV = c(,210,))
    fixef(tvCl = c(,13,))
    fixef(tvTlag = c(0,0.15,))
    ranef(diag(nCl,nV,nTlag) = c(0.36,0.36,1.2))
}
