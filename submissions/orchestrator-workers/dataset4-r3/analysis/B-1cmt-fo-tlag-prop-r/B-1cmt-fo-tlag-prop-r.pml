test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.1597)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag * exp(nTlag))
    fixef(tvKa = c(,5.834,))
    fixef(tvV = c(,106.25,))
    fixef(tvCl = c(,26.448,))
    fixef(tvTlag = c(0,0.3438,))
    ranef(diag(nCl,nV,nKa,nTlag) = c(0.0921,0.065,1.743,0.601))
}
