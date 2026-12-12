--[[---------------------------------------------------------------------------
  Arrêt cardio-respiratoire, réanimation, défibrillation, mort.
  - Rythmes choquables (FV, TV sans pouls) : chance de RACS par choc (données :
    "rosc:0.35"), +5 % adrénaline et +10 % amiodarone après le 3e choc.
  - Non choquables (AESP, asystolie) : un tirage par cycle de 2 min de massage,
    meilleur avec l'adrénaline des 4 dernières minutes.
  - Une cause réversible non traitée (4H-4T) divise fortement les chances.
  - "Souffrance cérébrale" : 1/s sans massage, 0,2/s avec ; mort à ACRDelaiMort.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local D = MEDIC.Data

local function blessureRythme(r)
  if r == "FV" or r == "TVSP" then return "acr_fv" elseif r == "AESP" then return "acr_aesp" end
  return "acr_asystolie"
end

function MEDIC.DeclencherACR(ply, rythme, inst)
  local P = MEDIC.Etat(ply)
  local now = CurTime()
  if not P.acr then
    P.acr = { t0 = now, chocs = 0, souffrance = 0, cycle_t = now, mce_cycle = 0, adre_t = nil, amio = 0, sans_ventil = 0 }
    P.tv = nil
    P.rosc_t = nil
    -- chute brutale des constantes
    P.vit.tas, P.vit.tad, P.vit.fr = 0, 0, 0
    MEDIC.Ressenti(ply, "res_acr")
    hook.Run("MEDIC_ACR", ply, rythme)
  end
  P.acr.rythme = rythme
  P.vit.rythme = rythme
  -- l'instance d'ACR ne doit pas lancer une deuxième instance identique
  if not inst then
    MEDIC.AjouterBlessure(ply, { blessure = blessureRythme(rythme), zone = "global", mecanisme = nil })
  end
  MEDIC.Modifie(P)
end

-- TV avec pouls (surdosage, contusion...) : peut dégénérer
function MEDIC.PasserTV(ply, P)
  if P.acr or P.tv then return end
  P.tv = CurTime()
end

function MEDIC.MCEActif(P)
  for _, c in pairs(P.continus) do if c.tx == "mce" then return c end end
end

-- Causes réversibles non traitées
function MEDIC.CausesReversibles(P)
  local out = {}
  local function plaie(id) return MEDIC.APlaie(P, id, true) end
  if (P.perte_pct or 0) >= 40 then out[#out + 1] = "hypovolemie" end
  if plaie("obstruction_va") or plaie("hypoxie_grave") or (plaie("arret_respiratoire") and not P.ventile)
    or (P.acr and P.acr.sans_ventil > 180) then out[#out + 1] = "hypoxie" end
  if plaie("pneumothorax_compressif") then out[#out + 1] = "pneumothorax" end
  if plaie("tamponnade") then out[#out + 1] = "tamponnade" end
  if (plaie("crush_syndrome") or plaie("rhabdomyolyse")) and not (P.medocActifs and P.medocActifs.calcium) then out[#out + 1] = "hyperkaliemie" end
  if P.vit.temp < 30 then out[#out + 1] = "hypothermie" end
  if plaie("intox_cyanure_grave") then out[#out + 1] = "toxique" end
  if plaie("embolie_gazeuse") or plaie("embolie_graisseuse") then out[#out + 1] = "thrombose" end
  if plaie("engagement") then out[#out + 1] = "cerebral" end
  return out
end

local function facteurCauses(P)
  local n = #MEDIC.CausesReversibles(P)
  if P.incompatible then return 0 end
  if n == 0 then return 1 end
  return 0.12 / n
end

function MEDIC.RACS(ply, P, raison)
  local now = CurTime()
  for _, inst in ipairs(P.blessures) do
    local B = D.blessures[inst.blessure]
    if B and B.effets.rythme and not inst.gueri then MEDIC.Guerir(ply, inst, "racs") end
  end
  P.acr = nil
  P.rosc_t = now
  P.tv = nil
  local V = P.vit
  V.rythme = "TACHY"
  V.fc = 115
  V.tas = 80
  V.tad = 50
  V.etco2 = 48
  V.gcs = 3
  -- arrêt du massage
  for k, c in pairs(P.continus) do if c.tx == "mce" then P.continus[k] = nil end end
  MEDIC.Journal(ply, MEDIC.L("j_racs"))
  hook.Run("MEDIC_RACS", ply, raison)
  MEDIC.Modifie(P)
end

function MEDIC.Deces(ply, raison)
  local P = MEDIC.Etat(ply)
  if P.mort then return end
  P.mort = true
  hook.Run("MEDIC_Deces", ply, raison)
  if not ply:IsPlayer() then
    ply:SetNWBool("MedicMort", true)
    ply:SetColor(Color(120, 120, 140))
    return
  end
  if IsValid(ply.MedicRag) then
    local pos = ply.MedicRag:GetPos()
    MEDIC.Relever(ply, true)
    ply:SetPos(pos)
  end
  if C.ActionMort == "kill" then ply:Kill() end
end

function MEDIC.TickACR(ply, P, dt)
  local A = P.acr
  local V = P.vit
  local now = CurTime()
  local mce = MEDIC.MCEActif(P)
  -- qualité du massage (rythme du soignant, 1 sans QTE)
  local q = mce and (mce.qualite or 1) or 0
  if q < 0.2 then mce, q = nil, 0 end
  V.fc = 0
  V.tas, V.tad = mce and math.Round(20 + 25 * q) or 0, mce and math.Round(5 + 10 * q) or 0
  V.perf = mce and 0.25 * q or 0
  V.fr = P.ventile and 10 or 0
  V.spo2 = math.max(40, V.spo2 - (P.ventile and 0.1 or 0.8) * dt)
  V.gcs = 3
  V.etco2 = mce and (P.ventile and math.Rand(8, 12) + 8 * q or 4 + 4 * q) or (P.ventile and 4 or 0)
  V.rythme = A.rythme
  if A.rythme == "AESP" then V.fc = math.max(25, 60 - (now - A.t0) / 10) end

  A.souffrance = A.souffrance + (mce and (1 - 0.8 * q) or 1) * dt
  if not P.ventile then A.sans_ventil = A.sans_ventil + dt else A.sans_ventil = math.max(0, A.sans_ventil - dt * 0.5) end
  if mce then A.mce_cycle = A.mce_cycle + dt * q end

  -- Rythmes non choquables : un tirage par cycle de 2 min
  if now - A.cycle_t >= 120 then
    local qualite = math.Clamp(A.mce_cycle / 120, 0, 1)
    A.cycle_t, A.mce_cycle = now, 0
    if A.rythme == "AESP" or A.rythme == "ASYSTOLIE" then
      local p = (A.rythme == "AESP") and 0.08 or 0.02
      if A.adre_t and now - A.adre_t < 300 then p = p + ((A.rythme == "AESP") and 0.10 or 0.05) end
      p = p * qualite * facteurCauses(P)
      if math.random() < p then MEDIC.RACS(ply, P, "cycle") return end
      -- l'asystolie peut se "fibriller" sous adrénaline
      if A.rythme == "ASYSTOLIE" and A.adre_t and now - A.adre_t < 300 and math.random() < 0.08 then
        MEDIC.DeclencherACR(ply, "FV")
      end
    end
  end

  if A.souffrance >= (C.ACRDelaiMort or 600) or now - A.t0 >= (C.ACRDureeMax or 2400) then
    MEDIC.Deces(ply, "acr")
  end
end

-- Déclencheurs physiologiques de l'arrêt
function MEDIC.VerifierACRPhysio(ply, P, dt)
  local V = P.vit
  if P.incompatible then MEDIC.DeclencherACR(ply, "ASYSTOLIE") return end
  if V.tas < 45 then P.bas_debit = (P.bas_debit or 0) + dt else P.bas_debit = 0 end
  if V.spo2 < 50 then P.hypoxie_t = (P.hypoxie_t or 0) + dt else P.hypoxie_t = 0 end
  if P.bas_debit >= 20 then MEDIC.DeclencherACR(ply, "AESP") return end
  if P.hypoxie_t >= 45 then MEDIC.DeclencherACR(ply, math.random() < 0.7 and "AESP" or "ASYSTOLIE") return end
  if V.temp < 28 then MEDIC.DeclencherACR(ply, "FV") return end
  if P.vit.gcs <= 3 and (P.perte_pct or 0) >= 55 then MEDIC.DeclencherACR(ply, "AESP") return end
  if P.tv and CurTime() - P.tv > 90 and math.random() < 0.01 * dt then
    MEDIC.DeclencherACR(ply, "TVSP") return
  end
end

---------------------------------------------------------------------------
-- Défibrillateur
---------------------------------------------------------------------------
function MEDIC.DefibAnalyse(ply, soignant)
  local P = MEDIC.Etat(ply)
  local F = P.defib
  if MEDIC.MCEActif(P) then
    F.message = "dae_ne_touchez_pas"
    F.analyse = nil
    MEDIC.Modifie(P)
    return
  end
  F.analyse = "cours"
  F.message = "dae_analyse"
  MEDIC.Modifie(P)
  timer.Simple(5, function()
    if not IsValid(ply) or not ply.Medic or ply.Medic ~= P then return end
    if MEDIC.MCEActif(P) then F.analyse = nil F.message = "dae_ne_touchez_pas" MEDIC.Modifie(P) return end
    local R = MEDIC.Rythmes[P.vit.rythme]
    if P.acr and R and R.choquable then
      F.analyse = "choc"
      F.message = "dae_choc_recommande"
      F.energie = 150
      F.charge = 150
    else
      F.analyse = "pas_choc"
      F.message = "dae_pas_choc"
      F.charge = 0
    end
    MEDIC.Modifie(P)
  end)
end

function MEDIC.DefibCharger(ply, energie)
  local P = MEDIC.Etat(ply)
  local F = P.defib
  F.energie = math.Clamp(energie or F.energie or 150, 2, 360)
  F.en_charge = true
  F.message = "defib_charge"
  MEDIC.Modifie(P)
  timer.Simple(3, function()
    if not IsValid(ply) or ply.Medic ~= P then return end
    F.en_charge = false
    F.charge = F.energie
    F.message = "defib_pret"
    MEDIC.Modifie(P)
  end)
end

function MEDIC.DefibChoc(ply, soignant)
  local P = MEDIC.Etat(ply)
  local F = P.defib
  if (F.charge or 0) <= 0 then return end
  local J = F.charge
  F.charge = 0
  hook.Run("MEDIC_Choc", soignant, ply, J, (MEDIC.Rythmes[P.vit.rythme] or {}).choquable == true)
  F.analyse = nil
  F.message = "defib_choc_delivre"
  local A = P.acr
  local V = P.vit
  local R = MEDIC.Rythmes[V.rythme] or {}
  -- le massage s'interrompt pendant le choc
  for k, c in pairs(P.continus) do if c.tx == "mce" then P.continus[k] = nil end end
  MEDIC.Journal(ply, MEDIC.L("j_choc", J, F.sync and " (synchro)" or ""), soignant)
  ply:EmitSound("medic/choc.wav", 70)
  local corps = MEDIC.CorpsDe(ply)
  if IsValid(corps) then
    local phys = corps:GetPhysicsObjectNum(1)
    if IsValid(phys) then phys:ApplyForceCenter(Vector(0, 0, 9000)) end
  end
  if A and R.choquable then
    A.chocs = A.chocs + 1
    local p = 0.35
    if A.chocs >= 3 then
      if A.adre_t and CurTime() - A.adre_t < 300 then p = p + 0.05 end
      if A.amio >= 300 then p = p + 0.10 end
    end
    if J < 120 then p = p * 0.6 end
    p = p * facteurCauses(P)
    if math.random() < p then
      MEDIC.RACS(ply, P, "choc")
    elseif math.random() < 0.08 then
      MEDIC.DeclencherACR(ply, "ASYSTOLIE")
    end
  elseif not A then
    -- choc sur un cœur qui bat
    if F.sync and R.sync then
      if math.random() < 0.65 then P.tv = nil V.rythme = "RS" V.fc = 95 end
    elseif not F.sync then
      if math.random() < 0.3 then MEDIC.DeclencherACR(ply, "FV") end
    end
    MEDIC.AjouterBlessure(ply, { blessure = "brulure_1", zone = "thorax", mecanisme = "ELECTRIQUE" })
  end
  MEDIC.Modifie(P)
end
