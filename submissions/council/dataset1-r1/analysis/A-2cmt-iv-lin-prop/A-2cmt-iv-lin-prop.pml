test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2 * exp(nV2))
    stparm(Cl2 = tvCl2 * exp(nCl2))
    fixef(tvV = c(,25,))
    fixef(tvCl = c(,2.7,))
    fixef(tvV2 = c(,10,))
    fixef(tvCl2 = c(,2,))
    ranef(diag(nCl,nV,nCl2,nV2) = c(0.6,0.15,0.1,0.1))
}
