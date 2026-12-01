test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvKa = c(,1,))
    fixef(tvV = c(,220,))
    fixef(tvCl = c(,15,))
    ranef(diag(nCl,nV,nKa) = c(0.36,0.36,0.125))
}
