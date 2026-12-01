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
    fixef(tvV = c(,15,))
    fixef(tvCl = c(,6,))
    fixef(tvV2 = c(,30,))
    fixef(tvCl2 = c(,6,))
    ranef(block(nCl,nV) = c(0.36,0.024,0.16))
}
