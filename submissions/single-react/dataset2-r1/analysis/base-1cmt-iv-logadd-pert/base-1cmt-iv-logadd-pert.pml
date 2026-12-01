test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.5)
    observe(CObs=C * exp( CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,6,))
    fixef(tvCl = c(,0.5,))
    ranef(diag(nCl,nV) = c(0.8,0.02))
}
