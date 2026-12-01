test(){
    cfMicro(A1,Cl/V)
    dosepoint(A1)
    C = A1 / V
    error(CEps=0.21)
    observe(CObs=C * ( 1 + CEps))
    stparm(V = tvV * exp(nV))
    stparm(Cl = tvCl * exp(nCl))
    fixef(tvV = c(,30,))
    fixef(tvCl = c(,2.6,))
    ranef(block(nCl,nV) = c(0.08,0.00848528,0.09))
}
