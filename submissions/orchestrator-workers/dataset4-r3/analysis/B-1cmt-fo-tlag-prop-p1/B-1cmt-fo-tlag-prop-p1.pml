test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    fixef(tvKa = c(,1.5,))
    fixef(tvV = c(,220,))
    fixef(tvCl = c(,15,))
    fixef(tvTlag = c(0,0.4,))
    ranef(diag(nCl,nV,nKa,nTlag) = c(0.36,0.36,0.125,1))
}
