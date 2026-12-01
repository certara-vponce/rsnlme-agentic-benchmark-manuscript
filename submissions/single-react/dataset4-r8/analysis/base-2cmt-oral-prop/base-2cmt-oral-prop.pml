test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2)
    stparm(Cl2 = tvCl2)
    fixef(tvKa = c(,2,))
    fixef(tvV = c(,70,))
    fixef(tvCl = c(,26,))
    fixef(tvV2 = c(,50,))
    fixef(tvCl2 = c(,15,))
    ranef(diag(nCl,nV,nKa) = c(0.09,0.09,0.25))
}
