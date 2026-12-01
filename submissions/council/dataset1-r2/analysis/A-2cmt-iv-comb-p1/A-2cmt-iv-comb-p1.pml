test(){
    cfMicro(A1,Cl/V, Cl2/V, Cl2/V2)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.3)
    observe(CObs=C + CEps * sqrt(1 + C^2 * (CMultStdev/sigma())^2))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    stparm(V2 = tvV2 * exp(nV2))
    stparm(Cl2 = tvCl2)
    stparm(CMultStdev = tvCMultStdev)
    fixef(tvV = c(,15,))
    fixef(tvCl = c(,2.5,))
    fixef(tvV2 = c(,50,))
    fixef(tvCl2 = c(,1,))
    fixef(tvCMultStdev = c(,0.2,))
    ranef(diag(nCl,nV,nV2) = c(0.1,0.4,0.4))
}
