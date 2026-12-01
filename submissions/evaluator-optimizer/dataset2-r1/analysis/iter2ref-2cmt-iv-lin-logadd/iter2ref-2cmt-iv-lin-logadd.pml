test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.26)
    observe(CObs=C * exp( CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2)
    stparm(Cl2 = tvCl2)
    fixef(tvV = c(,2.6,))
    fixef(tvCl = c(,0.25,))
    fixef(tvV2 = c(,1.5,))
    fixef(tvCl2 = c(,0.4,))
    ranef(diag(nCl,nV) = c(0.08,0.075))
}
