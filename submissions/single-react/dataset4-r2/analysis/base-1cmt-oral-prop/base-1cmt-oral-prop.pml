test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvKa = c(,3,))
    fixef(tvV = c(,100,))
    fixef(tvCl = c(,30,))
    ranef(diag(nCl,nV,nKa) = c(0.09,0.09,0.3))
}
