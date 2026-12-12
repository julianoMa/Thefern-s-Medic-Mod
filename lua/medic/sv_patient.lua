--[[---------------------------------------------------------------------------
  État du patient (serveur) et instances de blessures.
  Une instance :
    { uid, blessure, zone, cote, mecanisme, t, degats, k (intensité 1..2),
      perte_int_ml (cumul du saignement interne de CETTE instance),
      traitements = { [tx] = true } (historique, utilisé par l'imagerie),
      pending = { {id, reste, total} } (complications programmées),
      gueri, parent, img = {} (mémo imagerie) }
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local D = MEDIC.Data
local C = MEDIC.Config

function MEDIC.NouvelEtat()
  local b = D.base
  return {
    blessures = {}, uid = 0, version = 0,
    volume = b.volume_ml, perte_ext_ml = 0, perte_int_ml = 0, cristalloides = 0, transfuse = 0,
    vit = { fc = b.fc, tas = b.tas, tad = b.tad, fr = b.fr, spo2 = b.spo2, temp = b.temp, gcs = b.gcs,
            douleur = 0, etco2 = b.etco2, rythme = "RS", perf = 1 },
    doses = {}, dispositifs = {}, continus = {},
    journal = {}, constats = {},
    defib = { mode = (C.DefibSac == "dae") and "dae" or "manuel", energie = 150, charge = 0, sync = false },
    pni = nil, pni_auto = false,
    scb = 0, t_trauma = nil,
  }
end

MEDIC.Mannequins = MEDIC.Mannequins or {}
function MEDIC.Patients()
  local out = {}
  for _, p in ipairs(player.GetAll()) do out[#out + 1] = p end
  for i = #MEDIC.Mannequins, 1, -1 do
    local m = MEDIC.Mannequins[i]
    if IsValid(m) then out[#out + 1] = m else table.remove(MEDIC.Mannequins, i) end
  end
  return out
end
function MEDIC.IdPatient(e) return e:IsPlayer() and e:UserID() or (100000 + e:EntIndex()) end

function MEDIC.Etat(ply)
  if not ply.Medic then ply.Medic = MEDIC.NouvelEtat() end
  return ply.Medic
end

function MEDIC.Modifie(P) P.version = (P.version or 0) + 1 end

-- Journal d'intervention (fiche bilan partagée entre soignants)
function MEDIC.Journal(ply, texte, auteur)
  local P = MEDIC.Etat(ply)
  table.insert(P.journal, { h = MEDIC.Heure(), t = texte, a = auteur and auteur:Nick() or nil })
  while #P.journal > 80 do table.remove(P.journal, 1) end
  MEDIC.Modifie(P)
end

-- Notification au blessé (ressenti)
util.AddNetworkString("MEDIC_Ressenti")
function MEDIC.Ressenti(ply, cle, ...)
  if not C.Notifications or not IsValid(ply) or not ply:IsPlayer() then return end
  net.Start("MEDIC_Ressenti")
  net.WriteString(MEDIC.L(cle, ...))
  net.Send(ply)
end

function MEDIC.EstActive(P, inst)
  if inst.gueri then return false end
  if inst.suspendu_ventile and P.ventile then return false end
  return true
end

function MEDIC.APlaie(P, id, actif)
  for _, inst in ipairs(P.blessures) do
    if inst.blessure == id and (not actif or MEDIC.EstActive(P, inst)) then return inst end
  end
end

local function aleaDelai(d) return math.Rand(d[1], d[2]) * (C.EchelleTemps or 1) end

-- Ressenti immédiat selon la blessure
local function ressentiBlessure(ply, inst, B)
  if B.kind ~= "blessure" then return end
  local zone = MEDIC.NomZone(inst.zone, inst.cote)
  if inst.zone == "global" then zone = MEDIC.L("zone_global") end
  if B.gravite >= 4 then MEDIC.Ressenti(ply, "res_douleur_atroce", zone)
  elseif B.douleur >= 4 then MEDIC.Ressenti(ply, "res_douleur", zone) end
  if B.saignement >= 50 then MEDIC.Ressenti(ply, "res_saigne", zone) end
  if (B.effets.spo2 or 0) <= -6 or (B.effets.fr or 0) >= 6 then MEDIC.Ressenti(ply, "res_respire") end
  for _, f in ipairs(B.flags) do
    if f == "membre_inutilisable" or f == "boiterie_ou_arme_impossible" then MEDIC.Ressenti(ply, "res_membre", zone) end
    if f == "vision_floue" then MEDIC.Ressenti(ply, "res_vision") end
    if f == "sourd" then MEDIC.Ressenti(ply, "res_sourd") end
    if f == "paralysie" or f == "paralysie_possible" then MEDIC.Ressenti(ply, "res_fourmis") end
  end
end

--[[ Ajoute une blessure. r = { blessure, zone, cote, mecanisme, degats, parent }
     Renvoie l'instance (nouvelle ou existante renforcée). ]]
function MEDIC.AjouterBlessure(ply, r)
  local B = D.blessures[r.blessure]
  if not B or not MEDIC.EnVie(ply) then return end
  local P = MEDIC.Etat(ply)
  local now = CurTime()
  P.t_trauma = P.t_trauma or now

  -- Même blessure, même zone, même côté : exposition répétée -> intensité
  for _, inst in ipairs(P.blessures) do
    if inst.blessure == r.blessure and inst.zone == r.zone and inst.cote == r.cote and not inst.gueri then
      inst.k = math.min(inst.k * D.regles.exposition_repetee_mult, D.regles.exposition_repetee_max)
      inst.degats = (inst.degats or 0) + (r.degats or 0)
      MEDIC.Modifie(P)
      return inst
    end
  end
  local actives = 0
  for _, inst in ipairs(P.blessures) do if not inst.gueri then actives = actives + 1 end end
  if actives >= C.MaxBlessures and B.kind == "blessure" then return end

  P.uid = P.uid + 1
  local inst = {
    uid = MEDIC.IdPatient(ply) * 10000 + P.uid, blessure = r.blessure, zone = r.zone or "global", cote = r.cote,
    mecanisme = r.mecanisme, t = now, degats = r.degats or 0, k = 1, perte_int_ml = 0,
    traitements = {}, pending = {}, img = {}, gueri = false, parent = r.parent,
  }
  -- Brûlures : surface corporelle touchée
  if table.HasValue(B.flags, "surface_brulee") then
    local cz = D.regles.brulure_couverture_zone
    local scb = D.scb[inst.zone] or (math.random(10, 40))
    inst.scb = math.Round(scb * math.Rand(cz[1], cz[2]), 1)
  end
  -- Complications programmées
  for _, c in ipairs(B.complications) do
    if math.random() < c.chance then
      local d = aleaDelai(c.delai)
      table.insert(inst.pending, { id = c.id, reste = d, total = d })
    end
  end
  table.insert(P.blessures, inst)
  MEDIC.Modifie(P)

  -- Arrêt cardiaque
  if B.effets.rythme then MEDIC.DeclencherACR(ply, B.effets.rythme, inst) end
  ressentiBlessure(ply, inst, B)
  hook.Run("MEDIC_BlessureAjoutee", ply, inst)
  return inst
end

-- Guérit une instance (annule ses complications)
function MEDIC.Guerir(ply, inst, raison)
  if inst.gueri then return end
  local P = MEDIC.Etat(ply)
  inst.gueri = true
  inst.t_gueri = CurTime()
  inst.pending = {}
  MEDIC.Modifie(P)
  hook.Run("MEDIC_BlessureGuerie", ply, inst, raison)
end

-- Soin complet (admin, respawn)
function MEDIC.Reinitialiser(ply)
  hook.Run("MEDIC_AvantReinit", ply)
  if not ply:IsPlayer() then
    ply.Medic = MEDIC.NouvelEtat()
    ply:SetNWBool("MedicMort", false)
    ply:SetNWBool("MedicACR", false)
    ply:SetColor(Color(255, 255, 255))
    return
  end
  if IsValid(ply.MedicRag) then MEDIC.Relever(ply, true) end
  ply.Medic = MEDIC.NouvelEtat()
  ply.MedicAction = nil
  ply:SetNWBool("MedicACR", false)
  ply:SetNWBool("MedicInconscient", false)
  MEDIC.EnvoyerVictime(ply, true)
end

-- Côté le plus pertinent d'une blessure pour l'affichage
function MEDIC.TexteInstance(inst)
  local s = MEDIC.NomBlessure(inst.blessure)
  if inst.zone ~= "global" then s = s .. " (" .. MEDIC.NomZone(inst.zone, inst.cote) .. ")" end
  return s
end

hook.Add("PlayerInitialSpawn", "MEDIC_Init", function(ply) ply.Medic = MEDIC.NouvelEtat() end)
hook.Add("PlayerSpawn", "MEDIC_Spawn", function(ply)
  if ply.MedicRelevage then return end
  MEDIC.Reinitialiser(ply)
end)
hook.Add("PlayerDeath", "MEDIC_Mort", function(ply)
  if IsValid(ply.MedicRag) then ply.MedicRag:Remove() end
  ply.MedicRag = nil
  ply.MedicAction = nil
  ply:SetNWEntity("MedicRagdoll", NULL)
end)
hook.Add("PlayerDisconnected", "MEDIC_Deco", function(ply)
  if IsValid(ply.MedicRag) then ply.MedicRag:Remove() end
end)
