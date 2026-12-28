-- Engine lock (PL18 11.13 / 12.17 / 13.12): throttle held at neutral
return function(L, U, M, A) return A.load("thrcut", "Engine lock", 0) end
