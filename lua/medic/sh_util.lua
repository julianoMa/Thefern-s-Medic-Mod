--[[---------------------------------------------------------------------------
  Outils partagés : index réseau stables, analyse des effets de traitement,
  catalogue des gestes (zone requise, appareil, catégorie).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local D = MEDIC.Data

MEDIC.Zones = { "tete", "cou", "thorax", "abdomen", "bassin", "bras", "jambe" }
MEDIC.ZoneIdx = {}
for i, z in ipairs(MEDIC.Zones) do MEDIC.ZoneIdx[z] = i end
MEDIC.ZoneIdx.global = 0

-- Index stables (tri alphabétique) pour transmettre des entiers au lieu de chaînes
local function index(tbl)
  local ids, idx = {}, {}
  for k in pairs(tbl) do ids[#ids + 1] = k end
  table.sort(ids)
  for i, k in ipairs(ids) do idx[k] = i end
  return ids, idx
end
MEDIC.BlessureIds, MEDIC.BlessureIdx = index(D.blessures)

---------------------------------------------------------------------------
-- Gestes : catégories, zone requise, dispositif persistant
--   zone   : nil = global, "choix" = le soignant choisit, sinon liste des zones possibles
--   cote   : true si un côté G/D est demandé pour bras/jambe (et thorax pour les gestes pleuraux)
--   dispo  : le geste laisse un dispositif en place (retirable)
--   continu: action maintenue (le soignant ne fait rien d'autre)
--   lieu   : "hopital" = nécessite un appareil (bloc)
---------------------------------------------------------------------------
MEDIC.Gestes = {
  -- Hémorragies
  compression_manuelle   = { cat = "hemorragie", zone = "choix", continu = true },
  pansement_compressif   = { cat = "hemorragie", zone = "choix", dispo = true },
  pansement_hemostatique = { cat = "hemorragie", zone = "choix", dispo = true },
  garrot                 = { cat = "hemorragie", zone = { "bras", "jambe" }, dispo = true },
  garrot_jonctionnel     = { cat = "hemorragie", zone = { "bras", "jambe", "bassin" }, dispo = true },
  ceinture_pelvienne     = { cat = "hemorragie", zone = { "bassin" }, dispo = true },
  -- Voies aériennes
  lva                    = { cat = "airway" },
  aspiration             = { cat = "airway" },
  canule_guedel          = { cat = "airway", dispo = true },
  pls                    = { cat = "airway", dispo = true },
  iot                    = { cat = "airway", dispo = true },
  cricothyroidotomie     = { cat = "airway", dispo = true, zonefixe = "cou" },
  -- Respiration
  o2_mhc                 = { cat = "respi", dispo = true },
  bavu                   = { cat = "respi", continu = true },
  pansement_3_cotes      = { cat = "respi", zone = { "thorax" }, dispo = true },
  exsufflation_aiguille  = { cat = "respi", zone = { "thorax" }, dispo = true },
  thoracostomie_doigt    = { cat = "respi", zone = { "thorax" } },
  drainage_thoracique    = { cat = "respi", zone = { "thorax" }, dispo = true },
  -- Circulation
  mce                    = { cat = "circu", continu = true },
  vvp                    = { cat = "circu", zone = { "bras", "jambe" }, dispo = true },
  vio                    = { cat = "circu", zone = { "jambe", "bras" }, dispo = true },
  pericardiocentese      = { cat = "circu", zonefixe = "thorax" },
  -- Immobilisation
  collier_cervical       = { cat = "immo", dispo = true, zonefixe = "cou" },
  matelas_coquille       = { cat = "immo", dispo = true },
  attelle                = { cat = "immo", zone = { "bras", "jambe" }, dispo = true },
  attelle_traction       = { cat = "immo", zone = { "jambe" }, dispo = true },
  -- Divers
  refroidissement        = { cat = "divers", zone = "choix" },
  lavage_abondant        = { cat = "divers", zone = "choix" },
  champ_humide           = { cat = "divers", zone = { "abdomen" }, dispo = true },
  couverture_survie      = { cat = "divers", dispo = true },
  decontamination        = { cat = "divers" },
  -- Monitorage (n'existent pas dans les données de blessures)
  scope                  = { cat = "monito", dispo = true },
  electrodes_defib       = { cat = "monito", dispo = true },
  capno                  = { cat = "monito", dispo = true },
  sonde_temp             = { cat = "monito", dispo = true },
  -- Hôpital
  bloc                   = { cat = "hopital", lieu = "medic_bloc" },
}
MEDIC.CategoriesGestes = { "hemorragie", "airway", "respi", "circu", "immo", "divers", "monito", "hopital" }
MEDIC.GesteIds, MEDIC.GesteIdx = index(MEDIC.Gestes)

-- Côté demandé pour cette zone ?
function MEDIC.ZoneACote(zone) return zone == "bras" or zone == "jambe" or zone == "thorax" end

---------------------------------------------------------------------------
-- Analyse des effets de traitement ("saignement*0.2;douleur-3;stabilise")
-- Renvoie une liste { {k="saignement_mult", v=0.2}, ... }
---------------------------------------------------------------------------
local cache = {}
function MEDIC.ParseEffet(s)
  if cache[s] then return cache[s] end
  local out = {}
  for part in string.gmatch(s, "[^;]+") do
    part = string.Trim(part)
    local e
    if part == "stop_saignement" then e = { k = "saign_ext", v = 0 }
    elseif part:match("^saignement_interne%*") then e = { k = "saign_int", v = tonumber(part:match("%*([%d%.]+)")) or 1 }
    elseif part:match("^saignement%*") then e = { k = "saign_ext", v = tonumber(part:match("%*([%d%.]+)")) or 1 }
    elseif part:match("^douleur%-") then e = { k = "douleur", v = -(tonumber(part:match("%-(%d+)")) or 0) }
    elseif part:match("^%a+%d*%+%d+$") then
      local stat, n = part:match("^(%a+%d*)%+(%d+)$")
      e = { k = "stat", stat = stat, v = tonumber(n) }
    elseif part == "stabilise" then e = { k = "minuterie", v = 0 }
    elseif part == "ralentit" then e = { k = "minuterie", v = 0.5 }
    elseif part == "accelere" then e = { k = "minuterie", v = 2 }
    elseif part:match("^previent:") then e = { k = "previent", v = part:sub(10) }
    elseif part == "guerison" then e = { k = "guerison" }
    elseif part == "guerison_lente" then e = { k = "guerison_lente" }
    elseif part:match("^guerison_si:") then e = { k = "guerison_si", v = part:sub(13) }
    elseif part == "guerison_tant_que_ventile" then e = { k = "suspendu_ventile" }
    elseif part:match("^recidive:") then e = { k = "recidive", v = tonumber(part:sub(10)) or 0 }
    elseif part:match("^transforme:") then e = { k = "transforme", v = part:sub(12) }
    elseif part:match("^note") then e = { k = "note", v = part:match("^note:(.+)$") }
    elseif part:match("^rosc") then
      e = { k = "rosc", v = tonumber(part:match("([%d%.]+)")) or 0, ajout = part:find("+", 1, true) ~= nil,
            apres3 = part:find("3e choc", 1, true) ~= nil }
    end
    if e then out[#out + 1] = e end
  end
  cache[s] = out
  return out
end

-- Pour chaque blessure : traitements indexés par tx -> liste d'effets
MEDIC.TxParBlessure = {}
for id, b in pairs(D.blessures) do
  local t = {}
  for _, e in ipairs(b.traitements) do
    t[e.tx] = t[e.tx] or {}
    for _, x in ipairs(MEDIC.ParseEffet(e.effet)) do table.insert(t[e.tx], x) end
  end
  MEDIC.TxParBlessure[id] = t
end

-- Bits des drapeaux ressentis par la victime (envoyés au client)
MEDIC.FlagBits = {
  inconscient = 1, membre_inutilisable = 2, boiterie = 4, boiterie_ou_arme_impossible = 8, vision_floue = 16,
  sourd = 32, immobile = 64, paralysie = 128, paralysie_possible = 256, surface_brulee = 512,
  bras_out = 1024, jambe_out = 2048, acr = 4096, ventile = 8192, intube = 16384, acouphene = 32768,
}

function MEDIC.EstAdmin(ply)
  if not IsValid(ply) then return true end -- console
  return MEDIC.Config.GroupesAdmin[ply:GetUserGroup()] == true or ply:IsSuperAdmin()
end

-- Patients non-joueurs : mannequins de test (ragdolls marqués)
function MEDIC.EstMannequin(e) return IsValid(e) and e:GetNWBool("MedicMannequin", false) end
function MEDIC.Nom(e)
  if not IsValid(e) then return "?" end
  if e:IsPlayer() then return e:Nick() end
  return e:GetNWString("MedicNom", "Mannequin")
end
function MEDIC.EnVie(e)
  if not IsValid(e) then return false end
  if e:IsPlayer() then return e:Alive() end
  return MEDIC.EstMannequin(e) and not e:GetNWBool("MedicMort", false)
end
-- Corps physique au sol d'un patient (ragdoll du joueur inconscient, ou le mannequin lui-même)
function MEDIC.CorpsDe(e)
  if not IsValid(e) then return nil end
  if e:IsPlayer() then return IsValid(e.MedicRag) and e.MedicRag or nil end
  return e
end

-- Retrouve le patient derrière une entité (joueur, son ragdoll, ou mannequin)
function MEDIC.PatientDe(ent)
  if not IsValid(ent) then return nil end
  if ent:IsPlayer() then return ent end
  if MEDIC.EstMannequin(ent) then return ent end
  local o = ent:GetNWEntity("MedicProprio")
  if IsValid(o) and o:IsPlayer() then return o end
  return nil
end

function MEDIC.Heure()
  return os.date("%H:%M:%S")
end

---------------------------------------------------------------------------
-- Mouvement du blessé (partagé pour la prédiction)
---------------------------------------------------------------------------
hook.Add("SetupMove", "MEDIC_Mouvement", function(ply, mv, cmd)
  local bits = ply:GetNWInt("MedicFlags", 0)
  local douleur = ply:GetNWInt("MedicDouleur", 0)
  if bits == 0 and douleur < 7 then return end
  local mult = 1
  if bit.band(bits, MEDIC.FlagBits.jambe_out) ~= 0 then mult = mult * (MEDIC.Config.VitesseBoiterie or 0.55) end
  if douleur >= 8 then mult = mult * 0.8 end
  if mult < 1 then mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mult) end
end)

hook.Add("StartCommand", "MEDIC_Commandes", function(ply, cmd)
  local bits = ply:GetNWInt("MedicFlags", 0)
  local douleur = ply:GetNWInt("MedicDouleur", 0)
  if bits == 0 and douleur < 7 then return end
  if bit.band(bits, MEDIC.FlagBits.jambe_out) ~= 0 or douleur >= 7 then
    cmd:RemoveKey(IN_SPEED)
    if bit.band(bits, MEDIC.FlagBits.jambe_out) ~= 0 then cmd:RemoveKey(IN_JUMP) end
  end
  if bit.band(bits, MEDIC.FlagBits.bras_out) ~= 0 then
    local w = ply:GetActiveWeapon()
    if not (IsValid(w) and MEDIC.Config.CapacitesArmes[w:GetClass()]) then
      cmd:RemoveKey(IN_ATTACK)
      cmd:RemoveKey(IN_ATTACK2)
    end
  end
end)
