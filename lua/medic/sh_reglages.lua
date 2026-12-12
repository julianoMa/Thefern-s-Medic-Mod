--[[---------------------------------------------------------------------------
  Réglages modifiables en jeu par les admins (menu Q > Utilitaires > Medic Mod
  > Configuration) et présets. Les valeurs sont enregistrées côté serveur dans
  data/medic/config.json et envoyées à tous les clients.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}

-- t : "bool", "num" (min, max, dec = décimales) ou "choix" (liste)
MEDIC.Reglages = {
  { cat = "rg_cat_general", k = "Langue", t = "choix", choix = { "fr", "en" } },
  { cat = "rg_cat_general", k = "ExigerArme", t = "bool" },
  { cat = "rg_cat_general", k = "DistanceSoin", t = "num", min = 60, max = 220, dec = 0 },
  { cat = "rg_cat_general", k = "Debriefing", t = "bool" },
  { cat = "rg_cat_general", k = "DebriefVictime", t = "bool" },
  { cat = "rg_cat_qte", k = "QTE", t = "bool" },
  { cat = "rg_cat_qte", k = "QTEDifficulte", t = "num", min = 0.4, max = 2.5, dec = 1 },
  { cat = "rg_cat_qte", k = "QTEPartAttente", t = "num", min = 0, max = 1, dec = 2 },
  { cat = "rg_cat_qte", k = "QTEEchecsMax", t = "num", min = 1, max = 8, dec = 0 },
  { cat = "rg_cat_qte", k = "QTERythme", t = "bool" },
  { cat = "rg_cat_qte", k = "SensibiliteSouris", t = "num", min = 0.3, max = 3, dec = 1 },
  { cat = "rg_cat_medical", k = "EchelleTemps", t = "num", min = 0.25, max = 4, dec = 2 },
  { cat = "rg_cat_medical", k = "EchelleSaignement", t = "num", min = 0.25, max = 3, dec = 2 },
  { cat = "rg_cat_medical", k = "ACRDelaiMort", t = "num", min = 60, max = 1800, dec = 0 },
  { cat = "rg_cat_medical", k = "DelaiAbandon", t = "num", min = 0, max = 1200, dec = 0 },
  { cat = "rg_cat_medical", k = "RegenerationSang", t = "num", min = 0, max = 100, dec = 0 },
  { cat = "rg_cat_medical", k = "ChuteRealiste", t = "bool" },
  { cat = "rg_cat_medical", k = "Ragdoll", t = "bool" },
  { cat = "rg_cat_imagerie", k = "ImagerieCompteRendu", t = "bool" },
  { cat = "rg_cat_imagerie", k = "ImagerieEchelleDelais", t = "num", min = 0.1, max = 3, dec = 2 },
  { cat = "rg_cat_effets", k = "EffetsEcran", t = "bool" },
  { cat = "rg_cat_effets", k = "SonsCoeur", t = "bool" },
  { cat = "rg_cat_effets", k = "AlarmesSonores", t = "bool" },
  { cat = "rg_cat_effets", k = "Notifications", t = "bool" },
}
MEDIC.ReglagesIdx = {}
for _, r in ipairs(MEDIC.Reglages) do MEDIC.ReglagesIdx[r.k] = r end

MEDIC.Presets = {
  arcade = {
    QTEDifficulte = 0.7, QTEPartAttente = 0.15, QTEEchecsMax = 5, QTERythme = true, EchelleTemps = 2, EchelleSaignement = 0.5,
    ACRDelaiMort = 900, DelaiAbandon = 120, RegenerationSang = 20, ImagerieCompteRendu = true, ImagerieEchelleDelais = 0.4,
  },
  realiste = {
    QTEDifficulte = 1, QTEPartAttente = 0.3, QTEEchecsMax = 3, QTERythme = true, EchelleTemps = 1, EchelleSaignement = 1,
    ACRDelaiMort = 600, DelaiAbandon = 300, RegenerationSang = 0, ImagerieCompteRendu = true, ImagerieEchelleDelais = 1,
  },
  simulation = {
    QTEDifficulte = 1.4, QTEPartAttente = 0.5, QTEEchecsMax = 2, QTERythme = true, EchelleTemps = 0.8, EchelleSaignement = 1.3,
    ACRDelaiMort = 480, DelaiAbandon = 600, RegenerationSang = 0, ImagerieCompteRendu = false, ImagerieEchelleDelais = 1.2,
  },
}
MEDIC.PresetsOrdre = { "arcade", "realiste", "simulation" }

-- Valeur nettoyée selon le type du réglage (nil si invalide)
function MEDIC.ValeurReglage(k, v)
  local r = MEDIC.ReglagesIdx[k]
  if not r then return nil end
  if r.t == "bool" then return v == true or v == 1 or v == "1" or v == "true" end
  if r.t == "num" then
    v = tonumber(v)
    if not v then return nil end
    local m = 10 ^ (r.dec or 0)
    return math.Clamp(math.Round(v * m) / m, r.min, r.max)
  end
  if r.t == "choix" then return table.HasValue(r.choix, v) and v or nil end
end

function MEDIC.AppliquerReglages(t)
  for k, v in pairs(t or {}) do
    local x = MEDIC.ValeurReglage(k, v)
    if x ~= nil then MEDIC.Config[k] = x end
  end
end

function MEDIC.ExporterReglages()
  local t = {}
  for _, r in ipairs(MEDIC.Reglages) do t[r.k] = MEDIC.Config[r.k] end
  return t
end
