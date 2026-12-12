--[[---------------------------------------------------------------------------
  Moteur physiologique (serveur), une itération par MEDIC.Config.Tick.
  Volume sanguin -> classes de choc -> FC / TA / FR / conscience ; effets des
  blessures, des gestes en place, des médicaments ; SpO2, T°, EtCO2 ; rythme.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local D = MEDIC.Data
local C = MEDIC.Config
local clamp = math.Clamp

local function approche(x, cible, vHaut, vBas, dt)
  if x < cible then return math.min(cible, x + vHaut * dt) end
  return math.max(cible, x - vBas * dt)
end

-- Clé de dispositif / action continue
function MEDIC.Cle(tx, zone, cote) return tx .. "|" .. (zone or "") .. "|" .. (cote or "") end

local function correspond(d, inst)
  if not d.zone then return true end
  if d.zone ~= inst.zone then return false end
  return d.cote == nil or inst.cote == nil or d.cote == inst.cote
end

function MEDIC.ADispositif(P, tx)
  for _, d in pairs(P.dispositifs) do if d.tx == tx then return d end end
end

-- Traitements en vigueur sur une instance (dispositifs, actions continues, médicaments actifs)
function MEDIC.TxEnVigueur(P, inst)
  local set = {}
  for _, d in pairs(P.dispositifs) do if correspond(d, inst) then set[d.tx] = true end end
  for _, c in pairs(P.continus) do if correspond(c, inst) and (c.qualite or 1) >= 0.35 then set[c.tx] = true end end
  for id in pairs(P.medocActifs or {}) do set[id] = true end
  return set
end

-- Modificateurs d'une instance à partir des traitements en vigueur
function MEDIC.Mods(P, inst)
  local m = { ext = 1, int = 1, douleur = 0, stat = {}, vitesse = 1 }
  local tbl = MEDIC.TxParBlessure[inst.blessure]
  if not tbl then return m end
  for tx in pairs(MEDIC.TxEnVigueur(P, inst)) do
    local effs = tbl[tx]
    if effs then
      local estMedoc = MEDIC.Pharmaco[tx] ~= nil
      for _, e in ipairs(effs) do
        if e.k == "saign_ext" then m.ext = math.min(m.ext, e.v)
        elseif e.k == "saign_int" then m.int = math.min(m.int, e.v)
        elseif e.k == "douleur" and not estMedoc then m.douleur = m.douleur + e.v
        elseif e.k == "stat" then m.stat[e.stat] = (m.stat[e.stat] or 0) + e.v
        elseif e.k == "minuterie" then m.vitesse = (e.v == 0) and 0 or (m.vitesse * e.v) end
      end
    end
  end
  return m
end

-- Choc hémorragique : deltas FC / TAS en fonction du % de volume perdu (classes ATLS)
local function choc(perte)
  local fc, tas
  if perte < 15 then fc, tas = perte * 0.5, 0
  elseif perte < 30 then fc, tas = 7.5 + (perte - 15) * 1.8, -(perte - 15) * 0.7
  elseif perte < 40 then fc, tas = 34.5 + (perte - 30) * 2.5, -10.5 - (perte - 30) * 3
  else fc, tas = 59.5 + (perte - 40) * 1.2, -40.5 - (perte - 40) * 2.8 end
  return fc, tas
end

local function niveauxMedocs(P, now)
  local niv = {}
  for i = #P.doses, 1, -1 do
    local d = P.doses[i]
    local M = MEDIC.Pharmaco[d.id]
    if M.volume then
      if (d.reste or 0) <= 0 then table.remove(P.doses, i) end
    else
      local n = MEDIC.NiveauDose(d, now)
      if n < d.dose * 0.02 and now - d.t0 > (M.delai[d.voie] or 0) + 5 then table.remove(P.doses, i)
      else niv[d.id] = (niv[d.id] or 0) + n end
    end
  end
  return niv
end

local function minDose(M)
  local m = math.huge
  for _, p in ipairs(M.presentations) do m = math.min(m, p.dose) end
  return m
end

function MEDIC.TickPatient(ply, P, dt)
  local now = CurTime()
  local base = D.base
  local V = P.vit

  ------------------------------------------------------------------ Médicaments
  local niv = niveauxMedocs(P, now)
  P.niv = niv
  P.medocActifs = {}
  for id, n in pairs(niv) do
    local M = MEDIC.Pharmaco[id]
    if n >= minDose(M) * 0.25 then P.medocActifs[id] = true end
  end
  -- antagonistes
  P.antagoniste_opioide = clamp((niv.naloxone or 0) * 2.5, 0, 1)
  P.antagoniste_bzd = clamp((niv.flumazenil or 0) * 2.5, 0, 1)
  local acc = { fc = 0, tas = 0, fr = 0, spo2 = 0, gcs = 0, douleur = 0, temp = 0 }
  local drap = {}
  for id, n in pairs(niv) do
    local M = MEDIC.Pharmaco[id]
    local e = M.effets(n, P) or {}
    for k, v in pairs(e) do
      if acc[k] then acc[k] = acc[k] + v else drap[k] = math.max(drap[k] or 0, v) end
    end
    local S = M.surdosage
    if S and n > S.seuil and not (S.sauf and MEDIC.APlaie(P, S.sauf, true)) then
      for k, v in pairs(S.effets or {}) do acc[k] = (acc[k] or 0) + v end
      if S.rythme and not P.acr and V.rythme ~= "TV" and math.random() < (S.chance or 0) * dt then
        MEDIC.PasserTV(ply, P)
      end
      if not P["surdose_" .. id] then
        P["surdose_" .. id] = true
        hook.Run("MEDIC_Surdosage", ply, id, n)
      end
    end
  end
  P.drap_medoc = drap

  ------------------------------------------------------------------ Perfusions (volume)
  for _, d in ipairs(P.doses) do
    local M = MEDIC.Pharmaco[d.id]
    if M.volume and (d.reste or 0) > 0 then
      local q = math.min(d.reste, (M.debit[d.voie] or 0.5) * dt)
      d.reste = d.reste - q
      P.volume = math.min(base.volume_ml * 1.1, P.volume + q)
      if M.cristalloide then P.cristalloides = P.cristalloides + q else P.transfuse = P.transfuse + q end
    end
  end

  ------------------------------------------------------------------ Ventilation / voies aériennes
  local intube = MEDIC.ADispositif(P, "iot") or MEDIC.ADispositif(P, "cricothyroidotomie")
  local bavu = false
  for _, c in pairs(P.continus) do if c.tx == "bavu" and (c.qualite or 1) >= 0.35 then bavu = true end end
  P.ventile = (intube ~= nil) or bavu
  P.intube = intube ~= nil

  ------------------------------------------------------------------ Blessures
  local eff = { fc = 0, tas = 0, spo2 = 0, fr = 0, gcs = 0, temp = 0 }
  local flags, douleurs = {}, {}
  local perteExt, perteInt = 0, 0
  local pression = clamp(V.tas / 110, 0.2, 1.2)
  local coag = 1
  if V.temp < 35 then coag = coag * 1.2 end
  if P.cristalloides > 1500 then coag = coag * (1 + math.min(0.5, (P.cristalloides - 1500) / 3000)) end
  local echelle = (C.EchelleSaignement or 1) * pression * coag
  local scb = 0
  local nouvelles = {}

  for _, inst in ipairs(P.blessures) do
    local B = D.blessures[inst.blessure]
    if MEDIC.EstActive(P, inst) and B then
      local m = MEDIC.Mods(P, inst)
      inst.mods = m
      local k = math.min(inst.k, 1.5)
      -- saignements
      local ext = B.saignement * inst.k * m.ext * echelle / 60 * dt
      local int = B.saignement_interne * inst.k * m.int * echelle / 60 * dt
      if B.saignement > 0 and m.ext > 0 and inst.k > 0 then inst.saigne = true else inst.saigne = false end
      perteExt = perteExt + ext
      perteInt = perteInt + int
      inst.perte_int_ml = inst.perte_int_ml + int
      -- effets
      for st, v in pairs(B.effets) do
        if eff[st] then eff[st] = eff[st] + v * ((st == "fr" and v < -50) and 1 or k) end
      end
      for st, v in pairs(m.stat) do if eff[st] then eff[st] = eff[st] + v end end
      for _, f in ipairs(B.flags) do
        flags[f] = true
        if f == "membre_inutilisable" or f == "boiterie_ou_arme_impossible" or f == "boiterie" then
          if inst.zone == "bras" and f ~= "boiterie" then flags["bras_out_" .. (inst.cote or "D")] = true end
          if inst.zone == "jambe" then flags.jambe_out = true end
        end
      end
      douleurs[#douleurs + 1] = math.max(0, B.douleur * math.min(inst.k, 1.3) + m.douleur)
      if inst.scb then scb = scb + inst.scb end
      -- complications
      if m.vitesse > 0 then
        for i = #inst.pending, 1, -1 do
          local p = inst.pending[i]
          p.reste = p.reste - dt * m.vitesse
          if p.reste <= 0 then
            table.remove(inst.pending, i)
            nouvelles[#nouvelles + 1] = { inst = inst, id = p.id }
          end
        end
      end
      -- guérison lente / spontanée
      if inst.guerison_lente_t and now >= inst.guerison_lente_t then MEDIC.Guerir(ply, inst, "lente") end
      local gs = C.GuerisonSpontanee and C.GuerisonSpontanee[B.gravite]
      if gs and B.kind == "blessure" and (B.saignement == 0 or m.ext == 0) and (B.saignement_interne == 0 or m.int == 0)
        and now - inst.t > gs * (C.EchelleTemps or 1) and #inst.pending == 0 then
        MEDIC.Guerir(ply, inst, "spontanee")
      end
    elseif inst.gueri and inst.recidive_t and now >= inst.recidive_t then
      inst.recidive_t = nil
      inst.gueri = false
      MEDIC.Modifie(P)
    end
  end
  P.scb = scb
  -- pertes plasmatiques des brûlés
  if scb >= 10 then perteExt = perteExt + D.regles.perte_plasma_ml_min_par_pct_scb * scb / 60 * dt * 0.5 end

  P.volume = P.volume - perteExt - perteInt + (C.RegenerationSang or 0) / 60 * dt
  P.volume = math.max(0, math.min(P.volume, base.volume_ml * 1.1))
  P.perte_ext_ml = P.perte_ext_ml + perteExt
  P.perte_int_ml = P.perte_int_ml + perteInt
  P.debit_ext = perteExt / dt * 60
  local perte = clamp((base.volume_ml - P.volume) / base.volume_ml * 100, 0, 100)
  P.perte_pct = perte

  -- complications déclenchées
  for _, n in ipairs(nouvelles) do
    local ok = true
    if n.id == "choc_brule" and scb < D.regles.choc_brule_scb_min then ok = false end
    if ok then
      MEDIC.AjouterBlessure(ply, { blessure = n.id, zone = n.inst.zone, cote = n.inst.cote,
        mecanisme = n.inst.mecanisme, degats = 0, parent = n.inst.uid })
    end
  end

  ------------------------------------------------------------------ Douleur
  table.sort(douleurs, function(a, b) return a > b end)
  local dl = douleurs[1] or 0
  for i = 2, #douleurs do dl = dl + douleurs[i] * 0.25 end
  dl = clamp(dl + acc.douleur, 0, 10)
  V.douleur = dl

  ------------------------------------------------------------------ Constantes cibles
  local cfc, ctas = choc(perte)
  local fcT = base.fc + cfc + eff.fc + dl * 2.5 + acc.fc
  local tasT = base.tas + ctas + eff.tas + dl * 1.5 + acc.tas
  local tempT = base.temp + eff.temp + acc.temp
  if V.temp > 38 then fcT = fcT + (V.temp - 38) * 10 end
  if V.temp < 35 then fcT = fcT - (35 - V.temp) * 6 end
  if V.spo2 < 90 then fcT = fcT + (90 - V.spo2) * 0.8 end

  local apnee = (drap.apnee or 0) >= 1 or (drap.curare or 0) >= 1
  local frT = base.fr + eff.fr + dl * 0.4 + acc.fr
  if perte > 30 then frT = frT + 6 end
  if perte > 40 then frT = frT + 6 end
  if V.spo2 < 90 then frT = frT + 5 end
  if apnee or eff.fr <= -50 then frT = 0 end
  frT = math.max(0, frT)

  local o2 = MEDIC.ADispositif(P, "o2_mhc") ~= nil
  local spo2T = base.spo2 + eff.spo2 + acc.spo2
  if o2 and (frT > 4 or P.ventile) then spo2T = spo2T + 4 end
  if P.ventile then spo2T = spo2T + 4 end
  if perte > 40 then spo2T = spo2T - 4 end
  if frT < 6 and not P.ventile then spo2T = math.min(spo2T, 40 + frT * 6) end
  spo2T = clamp(spo2T, 40, 100)

  local gcsT = base.gcs + eff.gcs + acc.gcs
  if perte > 35 then gcsT = gcsT - 2 end
  if perte > 45 then gcsT = gcsT - 4 end
  if V.spo2 < 85 then gcsT = gcsT - 2 end
  if V.spo2 < 75 then gcsT = gcsT - 4 end
  if V.spo2 < 65 then gcsT = gcsT - 5 end
  if V.temp < 32 then gcsT = gcsT - 3 end
  if flags.inconscient then gcsT = math.min(gcsT, 7) end
  if (drap.sed or 0) >= 1 or (drap.curare or 0) >= 1 then gcsT = 3 end
  if P.rosc_t then gcsT = math.min(gcsT, 3 + (now - P.rosc_t) / 25) end
  gcsT = clamp(math.Round(gcsT), 3, 15)

  -- température : dérive lente
  local exposition = (perte > 30 or scb > 20 or MEDIC.APlaie(P, "noyade", true)) and not MEDIC.ADispositif(P, "couverture_survie")
  if exposition then tempT = math.min(tempT, 34) end
  if MEDIC.ADispositif(P, "couverture_survie") then tempT = math.max(tempT, math.min(37, V.temp + 0.5)) end

  ------------------------------------------------------------------ Lissage
  if P.acr then
    MEDIC.TickACR(ply, P, dt)
  else
    V.fc = approche(V.fc, clamp(fcT, 25, 220), 4, 4, dt)
    V.tas = approche(V.tas, clamp(tasT, 0, 250), 3, 4, dt)
    V.tad = math.max(0, V.tas * 0.58 + 4)
    V.fr = approche(V.fr, P.ventile and 12 or frT, 2, 2, dt)
    V.spo2 = approche(V.spo2, spo2T, 0.6, (frT < 4 and not P.ventile) and 1.2 or 0.8, dt)
    if gcsT < V.gcs - 3 then V.gcs = gcsT else V.gcs = approche(V.gcs, gcsT, 0.25, 0.5, dt) end
    V.perf = clamp((V.tas - 40) / 60, 0.05, 1)
    -- EtCO2 : bas en bas débit, haut en hypoventilation
    local et = base.etco2 - perte * 0.3
    if not P.ventile and V.fr < 10 then et = et + (10 - V.fr) * 2 end
    if V.fr <= 0 and not P.ventile then et = 0 end
    V.etco2 = approche(V.etco2, clamp(et, 0, 80), 3, 3, dt)
    V.rythme = MEDIC.RythmeSpontane(P, V)
    MEDIC.VerifierACRPhysio(ply, P, dt)
  end
  V.temp = approche(V.temp, clamp(tempT, 25, 42), 0.003, 0.003, dt)

  ------------------------------------------------------------------ Drapeaux, ragdoll, PV
  local bits = 0
  local FB = MEDIC.FlagBits
  for f, b in pairs(FB) do if flags[f] then bits = bit.bor(bits, b) end end
  if flags.bras_out_G and flags.bras_out_D then bits = bit.bor(bits, FB.bras_out) end
  if flags.jambe_out or flags.boiterie then bits = bit.bor(bits, FB.jambe_out) end
  if P.acr then bits = bit.bor(bits, FB.acr) end
  if P.ventile then bits = bit.bor(bits, FB.ventile) end
  if P.intube then bits = bit.bor(bits, FB.intube) end
  if P.acouphene_t and now < P.acouphene_t then bits = bit.bor(bits, FB.acouphene) end
  P.flags = flags
  P.bits = bits
  if ply:GetNWInt("MedicFlags", 0) ~= bits then ply:SetNWInt("MedicFlags", bits) end
  ply:SetNWInt("MedicDouleur", math.Round(dl))

  local inconscient = P.acr ~= nil or V.gcs <= 8
  local immobile = flags.immobile or flags.paralysie
  ply:SetNWBool("MedicInconscient", inconscient)
  ply:SetNWBool("MedicACR", P.acr ~= nil)
  if C.Ragdoll and ply:IsPlayer() then
    if (inconscient or immobile) and not IsValid(ply.MedicRag) then
      MEDIC.MettreAuSol(ply)
    elseif not inconscient and not immobile and IsValid(ply.MedicRag) and not P.transport then
      P.reveil = (P.reveil or 0) + dt
      if P.reveil >= 3 then P.reveil = 0 MEDIC.Relever(ply) end
    end
  end

  if C.SyncPV and (C.MultDegatsPV or 0) == 0 and ply:IsPlayer() then
    local hp = 100 - perte * 1.6 - (15 - V.gcs) * 3 - dl
    if P.acr then hp = 1 end
    ply:SetHealth(clamp(math.Round(hp), 1, ply:GetMaxHealth()))
  end
end

-- Rythme d'un cœur qui bat
function MEDIC.RythmeSpontane(P, V)
  if P.tv then return "TV" end
  if MEDIC.APlaie(P, "crush_syndrome", true) and not (P.medocActifs and P.medocActifs.calcium) then return "HYPERK" end
  if MEDIC.APlaie(P, "engagement", true) and V.fc < 50 then return "BRADY" end
  if MEDIC.APlaie(P, "contusion_myocardique", true) or MEDIC.APlaie(P, "electrisation", true) then return "ESV" end
  if MEDIC.APlaie(P, "rhabdomyolyse", true) then return "HYPERK" end
  if V.temp < 31 then return "BRADY" end
  if V.fc > 100 then return "TACHY" end
  if V.fc < 55 then return "BRADY" end
  return "RS"
end

-- Le patient a-t-il besoin du moteur ?
local function actif(P)
  return #P.blessures > 0 or #P.doses > 0 or P.acr or next(P.dispositifs) or next(P.continus)
    or P.volume < D.base.volume_ml - 1 or P.vit.spo2 < 97 or P.vit.gcs < 15
end

local prochain = 0
hook.Add("Think", "MEDIC_Physio", function()
  local now = CurTime()
  if now < prochain then return end
  local dt = C.Tick or 1
  prochain = now + dt
  for _, ply in ipairs(MEDIC.Patients()) do
    if MEDIC.EnVie(ply) and ply.Medic then
      local P = ply.Medic
      if actif(P) then
        local ok, err = pcall(MEDIC.TickPatient, ply, P, dt)
        if not ok then ErrorNoHalt("[Medic] " .. tostring(err) .. "\n") end
      end
      if ply:IsPlayer() then MEDIC.EnvoyerVictime(ply) end
    end
  end
end)
