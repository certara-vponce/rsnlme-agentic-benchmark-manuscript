test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.1)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvKa = c(,5,))
    fixef(tvV = c(,200,))
    fixef(tvCl = c(,13,))
    ranef(diag(nCl,nV,nKa) = c(0.36,0.02,4))
}
