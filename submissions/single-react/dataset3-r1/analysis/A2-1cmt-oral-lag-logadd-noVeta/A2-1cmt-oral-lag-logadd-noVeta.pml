test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.5)
    observe(CObs=C * exp( CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV)
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,2.5,))
    fixef(tvV = c(,50,))
    fixef(tvCl = c(,18,))
    fixef(tvTlag = c(0,0.35,))
    ranef(diag(nCl,nKa) = c(0.15,0.8))
}
