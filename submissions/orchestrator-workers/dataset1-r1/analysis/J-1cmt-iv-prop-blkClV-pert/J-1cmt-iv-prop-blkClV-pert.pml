test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.2)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,60,))
    fixef(tvCl = c(,5,))
    ranef(block(nCl,nV) = c(0.6,0.0464758,0.36))
}
