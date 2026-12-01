test(){
    cfMicro(A1,Cl/V, first = (Aa = Ka))
    dosepoint(Aa, tlag = Tlag)
    C = A1 / V
    error(CEps=0.35)
    observe(CObs=C * exp( CEps))
    stparm(Ka = tvKa * exp(nKa))
    stparm(V = tvV)
    stparm(Cl = tvCl * exp(nCl))
    stparm(Tlag = tvTlag)
    fixef(tvKa = c(,1.2,))
    fixef(tvV = c(,45,))
    fixef(tvCl = c(,22,))
    fixef(tvTlag = c(0,0.25,))
    ranef(diag(nCl,nKa) = c(0.25,0.6))
}
