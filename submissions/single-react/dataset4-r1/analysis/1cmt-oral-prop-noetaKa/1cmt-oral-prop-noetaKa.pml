test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa)
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvKa = c(,2.7,))
    fixef(tvV = c(,103,))
    fixef(tvCl = c(,26,))
    ranef(diag(nCl,nV) = c(0.1,0.1))
}
