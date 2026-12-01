test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * exp( CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,2.7,))
    fixef(tvCl = c(,0.25,))
    ranef(diag(nCl,nV) = c(0.09,0.09))
}
