--[[---------------------------------------------------------------------------
  QTE : chaque action minutée est découpée en petites épreuves à la souris.
    c = cible     : cliquer les points qui apparaissent avant qu'ils ne disparaissent
    j = jauge     : cliquer quand l'aiguille passe dans la zone verte
    m = maintenir : garder le clic enfoncé et relâcher dans la zone verte
    s = suivre    : garder le viseur dans le cercle qui bouge (geste de précision)
  Les gestes continus (MCE, BAVU, compression) se font au rythme :
    r = compressions thoraciques (100 à 120 / min)
    v = ventilation au ballon (1 insufflation toutes les 5 à 7 s)
    h = compression manuelle (garder le clic enfoncé)
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}

MEDIC.QTEGestes = {
  garrot = "mm", garrot_jonctionnel = "cmm", ceinture_pelvienne = "cm",
  pansement_compressif = "cm", pansement_hemostatique = "csm", pansement_3_cotes = "cs",
  exsufflation_aiguille = "sj", thoracostomie_doigt = "csm", drainage_thoracique = "csmj", pericardiocentese = "csj",
  collier_cervical = "cm", matelas_coquille = "ccm", attelle = "cm", attelle_traction = "cmm",
  refroidissement = "c", lavage_abondant = "cc", champ_humide = "c", couverture_survie = "c", decontamination = "ccc",
  lva = "j", aspiration = "s", canule_guedel = "j", pls = "m", o2_mhc = "c",
  iot = "jsm", cricothyroidotomie = "csjm",
  vvp = "sj", vio = "jm",
  scope = "cc", electrodes_defib = "c", capno = "c", sonde_temp = "c",
  bloc = "csmj", retirer = "c", echo = "sc",
}

MEDIC.QTEContinus = { mce = "r", bavu = "v", compression_manuelle = "h" }

-- Types d'épreuves pour une action. cle = id du geste, "ex_<examen>" ou "medoc_<voie>"
function MEDIC.TypesQTE(cle)
  if MEDIC.QTEGestes[cle] then return MEDIC.QTEGestes[cle] end
  local voie = cle:match("^medoc_(.+)$")
  if voie then
    if voie == "IV" or voie == "IO" then return "m" end -- pousser la seringue
    if voie == "IM" or voie == "SC" then return "j" end -- piquer au bon moment
    return "c"
  end
  return "c"
end

-- Rythme attendu pour un geste continu
MEDIC.QTERythmes = {
  r = { min = 0.5, max = 0.6, cible = 110 },   -- intervalle entre deux clics (s)
  v = { min = 5, max = 7, cible = 10 },
}
