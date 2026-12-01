test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.4)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,62,))
    fixef(tvCl = c(,1.3,))
    ranef(diag(nCl,nV) = c(1,0.4))
}
