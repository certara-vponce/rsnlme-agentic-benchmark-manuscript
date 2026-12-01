test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2 * exp(nV2))
    stparm(Cl2 = tvCl2)
    fixef(tvKa = c(,0.9,))
    fixef(tvV = c(,160,))
    fixef(tvCl = c(,12,))
    fixef(tvV2 = c(,60,))
    fixef(tvCl2 = c(,25,))
    ranef(diag(nCl,nV,nKa,nV2) = c(0.36,0.36,0.2,0.4))
}
