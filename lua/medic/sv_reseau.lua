--[[---------------------------------------------------------------------------
  Réseau (serveur)
  - MEDIC_Victime : état ressenti, envoyé au blessé lui-même (1/s, ~8 octets).
  - MEDIC_Ouvrir  : le soignant ouvre / ferme la fiche d'un patient.
  - MEDIC_Fiche   : état visible de la fiche (JSON compressé), seulement quand il change.
  - MEDIC_Scope   : constantes du moniteur (1/s), seulement si le scope est posé
                    et seulement aux soignants qui regardent ce patient.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local D = MEDIC.Data

util.AddNetworkString("MEDIC_Victime")
util.AddNetworkString("MEDIC_Ouvrir")
util.AddNetworkString("MEDIC_Fiche")
util.AddNetworkString("MEDIC_Scope")
util.AddNetworkString("MEDIC_OuvrirFiche")

function MEDIC.DemanderFiche(ply, ent)
  if not IsValid(ply) or not IsValid(MEDIC.PatientDe(ent)) then return end
  net.Start("MEDIC_OuvrirFiche")
  net.WriteEntity(ent)
  net.Send(ply)
end

function MEDIC.EnvoyerVictime(ply, force)
  local P = ply.Medic
  if not P then return end
  local V = P.vit
  local dr = P.drap_medoc or {}
  local sig = string.format("%d|%d|%d|%d|%d|%d", V.gcs, V.spo2, V.douleur, P.perte_pct or 0, P.bits or 0, (dr.halluc or 0) * 10)
  if not force and sig == ply.MedicSigVictime and (P.vit.fc or 0) == ply.MedicFcVictime then return end
  ply.MedicSigVictime = sig
  ply.MedicFcVictime = P.vit.fc
  net.Start("MEDIC_Victime")
  net.WriteUInt(math.Clamp(math.Round(V.gcs), 3, 15), 4)
  net.WriteUInt(math.Clamp(math.Round(V.spo2), 0, 100), 7)
  net.WriteUInt(math.Clamp(math.Round(V.douleur), 0, 10), 4)
  net.WriteUInt(math.Clamp(math.Round(P.perte_pct or 0), 0, 100), 7)
  net.WriteUInt(P.bits or 0, 16)
  net.WriteUInt(math.Clamp(math.Round((dr.halluc or 0) * 63), 0, 63), 6)
  net.WriteUInt(math.Clamp(math.Round(V.fc), 0, 255), 8)
  net.WriteFloat(ply.MedicSolDepuis or 0)
  net.Send(ply)
end

---------------------------------------------------------------------------
-- Fiche visible
---------------------------------------------------------------------------
local function fiche(patient)
  local P = MEDIC.Etat(patient)
  local f = {
    nom = MEDIC.Nom(patient), sol = IsValid(MEDIC.CorpsDe(patient)), version = P.version,
    disp = {}, cont = {}, saign = {}, pse = {}, perfs = {},
    journal = P.journal, constats = P.constats,
    defib = { mode = P.defib.mode, e = P.defib.energie, ch = P.defib.charge, enc = P.defib.en_charge,
              sync = P.defib.sync, an = P.defib.analyse, msg = P.defib.message },
    pni = P.pni, pni_auto = P.pni_auto, pni_cours = P.pni_fin ~= nil,
    transport = P.transport and IsValid(P.transport) and P.transport:Nick() or nil,
  }
  for k, d in pairs(P.dispositifs) do
    f.disp[#f.disp + 1] = { k = k, tx = d.tx, z = d.zone, c = d.cote, h = d.h, par = d.par }
  end
  for _, c in pairs(P.continus) do
    f.cont[#f.cont + 1] = { tx = c.tx, z = c.zone, c = c.cote, nom = c.nom }
  end
  -- hémorragies extérieures : visibles sans examen
  for _, inst in ipairs(P.blessures) do
    if MEDIC.EstActive(P, inst) and inst.saigne and inst.zone ~= "global" then
      local B = D.blessures[inst.blessure]
      local deb = B.saignement * (inst.mods and inst.mods.ext or 1)
      f.saign[#f.saign + 1] = { z = inst.zone, c = inst.cote, n = deb >= 150 and 3 or deb >= 50 and 2 or 1 }
    end
  end
  for _, d in ipairs(P.doses) do
    local M = MEDIC.Pharmaco[d.id]
    if M.perfusion and not M.volume and not d.arret then f.pse[#f.pse + 1] = { id = d.id, dose = d.dose } end
    if M.volume and (d.reste or 0) > 0 then f.perfs[#f.perfs + 1] = { id = d.id, reste = math.Round(d.reste) } end
  end
  return f
end

local function envoyerFiche(soignant, patient)
  local json = util.TableToJSON(fiche(patient))
  local data = util.Compress(json)
  net.Start("MEDIC_Fiche")
  net.WriteEntity(patient)
  net.WriteUInt(#data, 16)
  net.WriteData(data, #data)
  net.Send(soignant)
end

local function envoyerScope(soignant, patient)
  local P = MEDIC.Etat(patient)
  local V = P.vit
  local scope = MEDIC.ADispositif(P, "scope") ~= nil
  local elec = MEDIC.ADispositif(P, "electrodes_defib") ~= nil
  local capno = MEDIC.ADispositif(P, "capno") ~= nil
  local temp = MEDIC.ADispositif(P, "sonde_temp") ~= nil
  if not (scope or elec or capno or temp) then return end
  local R = MEDIC.Rythmes[V.rythme] or {}
  local mce = MEDIC.MCEActif(P) ~= nil
  net.Start("MEDIC_Scope")
  net.WriteEntity(patient)
  net.WriteBool(scope) net.WriteBool(elec) net.WriteBool(capno) net.WriteBool(temp)
  net.WriteUInt(MEDIC.RythmeIdx[V.rythme] or 1, 4)
  net.WriteUInt(math.Clamp(math.Round(V.fc), 0, 300), 9)
  local spo2ok = scope and R.pouls and not P.acr and V.perf > 0.1
  net.WriteUInt(spo2ok and math.Clamp(math.Round(V.spo2), 0, 100) or 127, 7)
  net.WriteUInt(math.Clamp(math.Round(V.perf * 15), 0, 15), 4)
  net.WriteUInt(math.Clamp(math.Round(V.fr), 0, 63), 6)
  net.WriteUInt(math.Clamp(math.Round(V.etco2), 0, 127), 7)
  net.WriteUInt(math.Clamp(math.Round(V.temp * 10), 0, 511), 9)
  net.WriteBool(mce)
  net.WriteBool(P.ventile == true)
  net.Send(soignant)
end

net.Receive("MEDIC_Ouvrir", function(_, ply)
  local ent = net.ReadEntity()
  local patient = MEDIC.PatientDe(ent)
  if not IsValid(patient) then ply.MedicFiche = nil return end
  if ply:GetPos():Distance(MEDIC.PosPatient(patient)) > C.DistanceSoin + 80 then return end
  ply.MedicFiche = patient
  ply.MedicFicheVersion = -1
end)

local t = 0
hook.Add("Think", "MEDIC_Reseau", function()
  local now = CurTime()
  if now < t then return end
  t = now + 0.25
  local scopeTick = math.floor(now) ~= math.floor(now - 0.25)
  for _, ply in ipairs(player.GetAll()) do
    local patient = ply.MedicFiche
    if patient then
      if not MEDIC.EnVie(patient) or ply:GetPos():Distance(MEDIC.PosPatient(patient)) > C.DistanceSoin + 200 then
        ply.MedicFiche = nil
        net.Start("MEDIC_Fiche") net.WriteEntity(NULL) net.WriteUInt(0, 16) net.Send(ply)
      else
        local P = MEDIC.Etat(patient)
        if ply.MedicFicheVersion ~= P.version then
          ply.MedicFicheVersion = P.version
          envoyerFiche(ply, patient)
        end
        if scopeTick then envoyerScope(ply, patient) end
      end
    end
  end
end)

---------------------------------------------------------------------------
-- Ce que tout le monde voit sur le patient (props, scope posé), 1 fois / s
--   MedicProps : "tx:zone:cote;..."  dispositifs, "~tx" gestes continus,
--                "!zone:cote:n" saignements extérieurs, "+id" perfusions en cours
--   MedicVit   : "fc|spo2|rythme|tas|tad|etco2|capno|mce|fr" si un scope ou des électrodes sont posés
---------------------------------------------------------------------------
local function propsDe(P)
  local t = {}
  for _, d in pairs(P.dispositifs) do t[#t + 1] = d.tx .. ":" .. (d.zone or "") .. ":" .. (d.cote or "") end
  for _, c in pairs(P.continus) do t[#t + 1] = "~" .. c.tx .. ":" .. (c.zone or "") .. ":" .. (c.cote or "") end
  for _, inst in ipairs(P.blessures) do
    if MEDIC.EstActive(P, inst) and inst.saigne and inst.zone ~= "global" then
      local B = D.blessures[inst.blessure]
      local deb = B.saignement * (inst.mods and inst.mods.ext or 1)
      if deb > 0 then t[#t + 1] = "!" .. inst.zone .. ":" .. (inst.cote or "") .. ":" .. (deb >= 150 and 3 or deb >= 50 and 2 or 1) end
    end
  end
  for _, d in ipairs(P.doses) do
    local M = MEDIC.Pharmaco[d.id]
    if M and (M.volume and (d.reste or 0) > 0 or (M.perfusion and not d.arret)) then t[#t + 1] = "+" .. d.id end
  end
  table.sort(t)
  return table.concat(t, ";")
end

local function vitDe(P)
  local scope = MEDIC.ADispositif(P, "scope") ~= nil
  local elec = MEDIC.ADispositif(P, "electrodes_defib") ~= nil
  if not (scope or elec) then return "" end
  local V = P.vit
  local R = MEDIC.Rythmes[V.rythme] or {}
  local spo2 = (scope and R.pouls and not P.acr and V.perf > 0.1) and math.Round(V.spo2) or -1
  local pni = P.pni or {}
  return string.format("%d|%d|%s|%d|%d|%d|%d|%d|%d", math.Round(V.fc), spo2, V.rythme or "RS", pni.tas or -1, pni.tad or -1,
    math.Round(V.etco2 or 0), MEDIC.ADispositif(P, "capno") and 1 or 0, MEDIC.MCEActif(P) and 1 or 0, math.Round(V.fr or 0))
end

timer.Create("MEDIC_Visible", 1, 0, function()
  for _, p in ipairs(MEDIC.Patients()) do
    local P = p.Medic
    if P then
      local props, vit = propsDe(P), vitDe(P)
      if p:GetNWString("MedicProps", "") ~= props then p:SetNWString("MedicProps", props) end
      if p:GetNWString("MedicVit", "") ~= vit then p:SetNWString("MedicVit", vit) end
    end
  end
end)
