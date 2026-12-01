test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2, first = (Aa = Ka))
    dosepoint(Aa)
    C = A1 / V
    error(CEps=0.24)
    observe(CObs=C * ( 1 + CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2 * exp(nV2))
    stparm(Cl2 = tvCl2)
    fixef(tvKa = c(,1.78,))
    fixef(tvV = c(,83.6,))
    fixef(tvCl = c(,24.9,))
    fixef(tvV2 = c(,28.8,))
    fixef(tvCl2 = c(,12.1,))
    ranef(diag(nCl,nV,nKa,nV2) = c(0.1,0.11,0.67,0.1))
}
