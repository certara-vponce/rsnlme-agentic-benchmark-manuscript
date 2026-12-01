test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2)
    stparm(Cl2 = tvCl2)
    fixef(tvV = c(,25,))
    fixef(tvCl = c(,3,))
    fixef(tvV2 = c(,8,))
    fixef(tvCl2 = c(,2,))
    ranef(block(nCl,nV) = c(0.09,0.006,0.04))
}
