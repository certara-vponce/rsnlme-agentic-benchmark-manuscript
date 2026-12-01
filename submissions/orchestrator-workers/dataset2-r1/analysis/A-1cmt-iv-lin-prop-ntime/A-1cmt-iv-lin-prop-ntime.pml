test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.25)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,2.8,))
    fixef(tvCl = c(,0.26,))
    ranef(diag(nCl,nV) = c(0.08,0.08))
}
