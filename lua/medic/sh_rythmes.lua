--[[---------------------------------------------------------------------------
  Rythmes cardiaques
  pouls    : le rythme génère un débit (pouls, pléthysmographie, PNI)
  choquable: la défibrillation est indiquée (DAE : "choc recommandé")
  sync     : cardioversion synchronisée possible (rythme organisé rapide avec pouls)
  Le tracé ECG est généré côté client (cl_scope.lua) à partir de l'id et de la FC.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Rythmes = {
  RS        = { pouls = true },
  TACHY     = { pouls = true },
  BRADY     = { pouls = true },
  FA        = { pouls = true, sync = true },
  ESV       = { pouls = true },
  HYPERK    = { pouls = true },
  BAV3      = { pouls = true },
  TV        = { pouls = true, sync = true },
  TVSP      = { pouls = false, choquable = true },
  FV        = { pouls = false, choquable = true },
  AESP      = { pouls = false },
  ASYSTOLIE = { pouls = false },
}
MEDIC.RythmeIds = { "RS", "TACHY", "BRADY", "FA", "ESV", "HYPERK", "BAV3", "TV", "TVSP", "FV", "AESP", "ASYSTOLIE" }
MEDIC.RythmeIdx = {}
for i, r in ipairs(MEDIC.RythmeIds) do MEDIC.RythmeIdx[r] = i end
