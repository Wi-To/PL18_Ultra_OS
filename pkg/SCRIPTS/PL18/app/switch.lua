-- Switches: live view of all controls on the TX16S silhouette
return function(L, U, M, A)
  local P = {}
  function P.draw(st, s) U.header(s, "Switches"); L.drawControls() end
  return P
end
