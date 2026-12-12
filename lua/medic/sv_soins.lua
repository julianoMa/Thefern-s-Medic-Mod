--[[---------------------------------------------------------------------------
  Soins : bilan, gestes, médicaments, dispositifs, défibrillateur, PNI.
  Toutes les actions arrivent par le message réseau MEDIC_Action et sont
  validées ici (distance, arme, capacité, hook MEDIC_PeutSoigner).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local D = MEDIC.Data
local L = MEDIC.L

util.AddNetworkString("MEDIC_Action")
util.AddNetworkString("MEDIC_Message")

function MEDIC.Message(ply, cle, ...)
  if not IsValid(ply) then return end
  net.Start("MEDIC_Message")
  net.WriteString(L(cle, ...))
  net.Send(ply)
end

---------------------------------------------------------------------------
-- Validation
---------------------------------------------------------------------------
function MEDIC.Capacites(ply)
  if not C.ExigerArme then return { ["*"] = true } end
  local w = ply:GetActiveWeapon()
  return IsValid(w) and C.CapacitesArmes[w:GetClass()] or nil
end

function MEDIC.PeutAgir(soignant, patient, cap)
  if not (IsValid(soignant) and soignant:Alive()) or IsValid(soignant.MedicRag) then return false end
  if not MEDIC.EnVie(patient) then return false end
  if soignant:GetPos():Distance(MEDIC.PosPatient(patient)) > C.DistanceSoin + (IsValid(MEDIC.CorpsDe(patient)) and 40 or 0) then
    return false, "err_distance"
  end
  if soignant == patient and not C.AutoSoin[cap] then return false, "err_auto" end
  local caps = MEDIC.Capacites(soignant)
  if not caps or not (caps["*"] or caps[cap]) then return false, "err_materiel" end
  if hook.Run("MEDIC_PeutSoigner", soignant, patient, cap) == false then return false, "err_refuse" end
  return true
end

---------------------------------------------------------------------------
-- Actions minutées (barre de progression côté client)
---------------------------------------------------------------------------
-- QTE : messages serveur -> client
--   1 début   : nom, types, pas, patient, zone
--   2 réponse : étapes faites, résultat (1 ok, 2 raté, 0 trop tôt), délai avant la suivante, essais restants
--   3 fin     : raison (0 annulé / interrompu, 1 réussi, 2 échoué)
util.AddNetworkString("MEDIC_QTE")
local function qte(ply, op, ecrire)
  net.Start("MEDIC_QTE")
  net.WriteUInt(op, 3)
  ecrire()
  net.Send(ply)
end

-- cle : id du geste ("garrot"), "ex_<examen>" ou "medoc_<voie>", pour choisir les épreuves QTE
function MEDIC.Lancer(soignant, patient, duree, nom, fn, cle, zone)
  if soignant.MedicAction then MEDIC.Message(soignant, "err_occupe") return end
  MEDIC.StopContinu(soignant)
  local now = CurTime()
  local A = { fin = now + duree, patient = patient, fn = fn, pos = soignant:GetPos(), cle = cle, debut = now }
  soignant.MedicAction = A
  soignant:SetNWString("MedicActNom", nom)
  soignant:SetNWFloat("MedicActDebut", now)
  -- les gestes continus (MCE, BAVU...) démarrent tout de suite : leur QTE est le rythme
  if C.QTE and not MEDIC.QTEContinus[cle or ""] then
    local types = MEDIC.TypesQTE(cle or "")
    A.types, A.n, A.faites, A.rates = types, #types, 0, 0
    A.pas = math.max(0.5, duree * (C.QTEPartAttente or 0.3) / #types)
    A.pret = now + A.pas
    A.fin = nil
    soignant:SetNWFloat("MedicActFin", now + 3600) -- occupé jusqu'à la fin des épreuves
    qte(soignant, 1, function()
      net.WriteString(nom) net.WriteString(types) net.WriteFloat(A.pas)
      net.WriteEntity(patient) net.WriteString(zone or "")
    end)
  else
    soignant:SetNWFloat("MedicActFin", now + duree)
  end
  hook.Run("MEDIC_ActionLancee", soignant, patient, cle, nom)
end

-- raison : 0 annulé / interrompu, 1 réussi, 2 échoué
local function finAction(ply, raison)
  local A = ply.MedicAction
  ply.MedicAction = nil
  ply:SetNWFloat("MedicActFin", 0)
  if A and A.types then qte(ply, 3, function() net.WriteUInt(raison or 0, 2) end) end
end
MEDIC.FinAction = finAction

local function terminer(ply, A)
  finAction(ply, 1)
  local ok, err = pcall(A.fn)
  if not ok then ErrorNoHalt("[Medic] " .. tostring(err) .. "\n") end
end

hook.Add("Think", "MEDIC_Actions", function()
  local now = CurTime()
  for _, ply in ipairs(player.GetAll()) do
    local A = ply.MedicAction
    if A then
      local p = A.patient
      if not MEDIC.EnVie(p) or not ply:Alive() or ply:GetPos():Distance(A.pos) > 60 then
        finAction(ply, 0)
        MEDIC.Message(ply, "err_interrompu")
      elseif A.types then
        -- épreuve ouverte depuis trop longtemps sans réponse (joueur parti, client bloqué)
        if now > A.pret + 30 then finAction(ply, 0) MEDIC.Message(ply, "err_interrompu") end
      elseif now >= A.fin then
        terminer(ply, A)
      end
    end
  end
end)

net.Receive("MEDIC_QTE", function(_, ply)
  local op = net.ReadUInt(2)
  local now = CurTime()
  if op == 1 then
    local etape = net.ReadUInt(4)
    local reussi = net.ReadBool()
    local A = ply.MedicAction
    if not A or not A.types or etape ~= A.faites + 1 then return end
    local function repondre(res, delai)
      qte(ply, 2, function()
        net.WriteUInt(A.faites, 4) net.WriteUInt(res, 2) net.WriteFloat(delai)
        net.WriteUInt(math.max(0, (C.QTEEchecsMax or 3) - A.rates), 4)
      end)
    end
    -- trop tôt (horloge du client en avance) : on redonne le délai sans pénalité
    if now < A.pret - 0.6 then repondre(0, A.pret - now) return end
    if reussi then
      A.faites = A.faites + 1
      if A.faites >= A.n then
        hook.Run("MEDIC_QTEResultat", ply, A.patient, A.cle, true)
        terminer(ply, A)
        return
      end
      A.pret = now + A.pas
      repondre(1, A.pas)
    else
      A.rates = A.rates + 1
      hook.Run("MEDIC_QTEResultat", ply, A.patient, A.cle, false)
      if A.rates >= (C.QTEEchecsMax or 3) then
        local nom = ply:GetNWString("MedicActNom", "")
        finAction(ply, 2)
        MEDIC.Message(ply, "qte_echec", nom)
        hook.Run("MEDIC_GesteRate", ply, A.patient, A.cle)
        return
      end
      A.pret = now + 0.9
      repondre(2, 0.9)
    end
  elseif op == 2 then
    -- qualité du rythme d'un geste continu (0..100)
    local q = math.Clamp(net.ReadUInt(7), 0, 100) / 100
    local c = ply.MedicContinu
    if not c or not C.QTERythme then return end
    local P = IsValid(c.patient) and c.patient.Medic
    local x = P and P.continus[c.cle]
    if x and x.soignant == ply then x.qualite = q x.qualite_t = now end
  end
end)

---------------------------------------------------------------------------
-- Actions continues (compression, MCE, ventilation au BAVU)
---------------------------------------------------------------------------
function MEDIC.StopContinu(soignant)
  local c = soignant.MedicContinu
  if not c then return end
  soignant.MedicContinu = nil
  soignant:SetNWString("MedicContinu", "")
  local patient = c.patient
  if IsValid(patient) and patient.Medic then
    local P = patient.Medic
    local x = P.continus[c.cle]
    if x and x.soignant == soignant then
      P.continus[c.cle] = nil
      MEDIC.Journal(patient, L("j_fin", MEDIC.NomTraitement(x.tx)), soignant)
    end
  end
end

timer.Create("MEDIC_Continus", 0.5, 0, function()
  local now = CurTime()
  for _, ply in ipairs(player.GetAll()) do
    local c = ply.MedicContinu
    if c then
      local p = c.patient
      if not MEDIC.EnVie(p) or not ply:Alive() or IsValid(ply.MedicRag)
        or ply:GetPos():Distance(MEDIC.PosPatient(p)) > C.DistanceSoin + 40 then
        MEDIC.StopContinu(ply)
      else
        local P = p.Medic
        local x = P and P.continus[c.cle]
        if x and C.QTE and C.QTERythme and now - (x.qualite_t or x.t) > 4 then x.qualite = 0 end
        -- massage sur un cœur qui bat : fractures de côtes possibles
        if x and x.tx == "mce" then
          x.duree = (x.duree or 0) + 0.5
          if x.duree >= 30 and not x.cotes then
            x.cotes = true
            if math.random() < 0.3 then MEDIC.AjouterBlessure(p, { blessure = "fracture_cotes", zone = "thorax", cote = "G", mecanisme = "CONTONDANT" }) end
          end
        end
      end
    end
  end
end)

---------------------------------------------------------------------------
-- Effets ponctuels d'un traitement sur une instance (données de blessures)
---------------------------------------------------------------------------
function MEDIC.EffetsPonctuels(ply, P, tx, inst, soignant)
  local effs = MEDIC.TxParBlessure[inst.blessure] and MEDIC.TxParBlessure[inst.blessure][tx]
  inst.traitements[tx] = true
  if not effs then return end
  local now = CurTime()
  local recid
  for _, e in ipairs(effs) do if e.k == "recidive" then recid = e.v end end
  for _, e in ipairs(effs) do
    if e.k == "guerison" then
      MEDIC.Guerir(ply, inst, tx)
      if recid and math.random() < recid then inst.recidive_t = now + math.Rand(120, 300) * (C.EchelleTemps or 1) end
    elseif e.k == "guerison_si" then
      if e.v == "inconscient" and P.vit.gcs <= 8 then MEDIC.Guerir(ply, inst, tx) end
    elseif e.k == "guerison_lente" then
      inst.guerison_lente_t = inst.guerison_lente_t or (now + 300 * (C.EchelleTemps or 1))
    elseif e.k == "suspendu_ventile" then
      inst.suspendu_ventile = true
    elseif e.k == "previent" then
      for i = #inst.pending, 1, -1 do if inst.pending[i].id == e.v then table.remove(inst.pending, i) end end
    elseif e.k == "transforme" then
      MEDIC.Guerir(ply, inst, tx)
      local n = MEDIC.AjouterBlessure(ply, { blessure = e.v, zone = inst.zone, cote = inst.cote, mecanisme = inst.mecanisme, parent = inst.uid })
      if n then n.perte_int_ml = inst.perte_int_ml n.traitements[tx] = true end
    elseif e.k == "note" and e.v and IsValid(soignant) then
      MEDIC.Message(soignant, "msg_note", e.v)
    end
  end
  MEDIC.Modifie(P)
end

local function instancesCiblees(P, zone, cote)
  local out = {}
  for _, inst in ipairs(P.blessures) do
    if not inst.gueri or inst.suspendu_ventile then
      if zone == nil or (inst.zone == zone and (cote == nil or inst.cote == nil or inst.cote == cote)) then
        out[#out + 1] = inst
      end
    end
  end
  return out
end

local function appareilProche(patient, classe)
  local pos = MEDIC.PosPatient(patient)
  for _, e in ipairs(ents.FindInSphere(pos, C.DistanceAppareil)) do
    if e:GetClass() == classe then return e end
  end
end

---------------------------------------------------------------------------
-- Gestes
---------------------------------------------------------------------------
local function texteGeste(tx, zone, cote)
  local s = MEDIC.NomTraitement(tx)
  if zone then s = s .. " (" .. MEDIC.NomZone(zone, cote) .. ")" end
  return s
end

-- Pré-requis et réussite. Renvoie ok, cléErreur
local function verifierGeste(P, tx, zone, cote, patient)
  local V = P.vit
  if tx == "iot" then
    if not P.acr and V.gcs > 8 then return false, "err_iot_reactif" end
    local p = 0.9
    if MEDIC.APlaie(P, "trauma_facial", true) or MEDIC.APlaie(P, "brulure_va", true) or MEDIC.APlaie(P, "oedeme_laryngé", true) then p = 0.6 end
    if math.random() > p then return false, "err_iot_echec" end
  elseif tx == "canule_guedel" then
    if V.gcs > 8 then return false, "err_guedel" end
  elseif tx == "lva" then
    if V.gcs > 8 then return false, "err_lva" end
  elseif tx == "bavu" then
    if not P.acr and V.gcs > 8 and V.fr >= 8 then return false, "err_bavu" end
  elseif tx == "mce" then
    if not P.acr and V.gcs > 8 then return false, "err_mce" end
  elseif tx == "vvp" then
    local p = P.acr and 0.35 or ((P.perte_pct or 0) > 30 and 0.6 or 0.9)
    if math.random() > p then return false, "err_vvp" end
  elseif tx == "vio" then
    if math.random() > 0.95 then return false, "err_vio" end
  elseif tx == "thoracostomie_doigt" then
    if not P.intube then return false, "err_thoraco" end
  elseif tx == "bloc" then
    if not appareilProche(patient, "medic_bloc") then return false, "err_bloc_salle" end
    if V.gcs > 8 and ((P.drap_medoc or {}).sed or 0) < 1 then return false, "err_bloc_anesthesie" end
  elseif tx == "pls" then
    if MEDIC.MCEActif(P) then return false, "err_pls_mce" end
  elseif tx == "capno" then
    -- pas de prérequis : capnographie sur sonde ou lunettes nasales
  end
  return true
end

function MEDIC.AppliquerGeste(patient, tx, zone, cote, soignant)
  local P = MEDIC.Etat(patient)
  local G = MEDIC.Gestes[tx]
  if not G then return end
  local ok, err = verifierGeste(P, tx, zone, cote, patient)
  if not ok then
    MEDIC.Message(soignant, err)
    MEDIC.Journal(patient, L("j_echec", texteGeste(tx, zone, cote)), soignant)
    if tx == "iot" then P.vit.spo2 = math.max(40, P.vit.spo2 - 6) end
    hook.Run("MEDIC_GesteEchoue", soignant, patient, tx, err)
    return
  end
  local now = CurTime()
  local cle = MEDIC.Cle(tx, zone, cote)
  if G.continu then
    P.continus[cle] = { tx = tx, zone = zone, cote = cote, soignant = soignant, t = now, nom = soignant:Nick() }
    P.continus[cle].qualite = 1
    soignant.MedicContinu = { patient = patient, cle = cle }
    soignant:SetNWString("MedicContinu", tx)
    soignant:SetNWEntity("MedicActPatient", patient)
    MEDIC.Journal(patient, L("j_debut", texteGeste(tx, zone, cote)), soignant)
  else
    if G.dispo then
      P.dispositifs[cle] = { tx = tx, zone = zone, cote = cote, t = now, h = MEDIC.Heure(), par = soignant:Nick() }
    end
    MEDIC.Journal(patient, texteGeste(tx, zone, cote), soignant)
  end

  -- effets ponctuels sur les blessures concernées
  local cibleZone = zone
  if G.zone == nil and not G.zonefixe then cibleZone = nil end
  if tx == "bloc" then cibleZone = nil end
  for _, inst in ipairs(instancesCiblees(P, cibleZone, cote)) do
    MEDIC.EffetsPonctuels(patient, P, tx, inst, soignant)
  end
  -- gestes particuliers
  if tx == "exsufflation_aiguille" then
    local pnx = false
    for _, inst in ipairs(P.blessures) do
      if not inst.gueri and inst.zone == "thorax" and (inst.cote == nil or inst.cote == cote)
        and inst.blessure:find("pneumothorax", 1, true) then pnx = true end
    end
    if not pnx and math.random() < 0.15 then
      MEDIC.AjouterBlessure(patient, { blessure = "pneumothorax_simple", zone = "thorax", cote = cote, mecanisme = "ARME_BLANCHE" })
    end
  elseif tx == "refroidissement" and P.scb > 20 then
    P.vit.temp = P.vit.temp - 0.8
  elseif tx == "pericardiocentese" then
    local t = MEDIC.APlaie(P, "tamponnade", true)
    if t then MEDIC.Guerir(patient, t, tx) if math.random() < 0.4 then t.recidive_t = now + math.Rand(120, 300) end end
  elseif tx == "scope" then
    P.pni_prochaine = now + 2
  end
  MEDIC.Modifie(P)
  hook.Run("MEDIC_Geste", soignant, patient, tx, zone, cote)
end

function MEDIC.RetirerDispositif(patient, cle, soignant)
  local P = MEDIC.Etat(patient)
  if cle:sub(1, 4) == "pse:" then
    local id = cle:sub(5)
    for _, d in ipairs(P.doses) do if d.id == id and not d.arret then d.arret = CurTime() end end
    MEDIC.Journal(patient, L("j_arret_pse", MEDIC.NomTraitement(id)), soignant)
    return
  end
  local d = P.dispositifs[cle]
  if not d then return end
  P.dispositifs[cle] = nil
  MEDIC.Journal(patient, L("j_retire", texteGeste(d.tx, d.zone, d.cote)), soignant)
end

---------------------------------------------------------------------------
-- Médicaments
---------------------------------------------------------------------------
function MEDIC.Administrer(patient, id, presIdx, voie, soignant)
  local P = MEDIC.Etat(patient)
  local M = MEDIC.Pharmaco[id]
  local pres = M and M.presentations[presIdx]
  if not pres or not table.HasValue(pres.voies, voie) then return end
  local V = P.vit
  local abord = MEDIC.VoiesVasculaires[voie]
  if abord and not MEDIC.ADispositif(P, abord) then MEDIC.Message(soignant, "err_abord_" .. abord) return end
  if voie == "PO" and V.gcs < 14 then MEDIC.Message(soignant, "err_po") return end
  if voie == "INH" and V.fr <= 2 and not P.ventile then MEDIC.Message(soignant, "err_inh") return end

  local now = CurTime()
  local txt = MEDIC.NomTraitement(id) .. " : " .. MEDIC.LabelPres(id, presIdx) .. " [" .. voie .. "]"
  MEDIC.Journal(patient, txt, soignant)
  -- sans circulation, rien ne passe hors IV / IO
  if P.acr and not abord then return end

  if M.perfusion and not M.volume then
    for _, d in ipairs(P.doses) do if d.id == id and not d.arret then d.arret = now end end
  end
  local dose = { id = id, dose = pres.dose, voie = voie, t0 = now, par = soignant:Nick() }
  if M.volume then dose.reste = pres.dose end
  table.insert(P.doses, dose)

  if P.acr and abord then
    if id == "adrenaline" and pres.dose >= 1 then P.acr.adre_t = now end
    if id == "amiodarone" and P.acr.chocs >= 3 then P.acr.amio = P.acr.amio + pres.dose end
  end
  -- contre-indications pratiques
  if M.ci_blessures then
    for _, inst in ipairs(P.blessures) do
      if not inst.gueri and table.HasValue(M.ci_blessures, inst.blessure) then
        for _, p in ipairs(inst.pending) do p.reste = p.reste * 0.5 end
      end
    end
  end
  if id == "suxamethonium" and (MEDIC.APlaie(P, "crush_syndrome", true) or MEDIC.APlaie(P, "rhabdomyolyse", true)) and math.random() < 0.5 then
    timer.Simple(60, function() if IsValid(patient) and patient.Medic == P then MEDIC.DeclencherACR(patient, "FV") end end)
  end
  if id == "amiodarone" and P.tv and not P.acr then
    timer.Simple(120, function() if IsValid(patient) and patient.Medic == P and math.random() < 0.5 then P.tv = nil end end)
  end

  -- effets sur les blessures à la prise d'effet
  local delai = M.delai[voie] or 0
  timer.Simple(delai, function()
    if not IsValid(patient) or patient.Medic ~= P then return end
    if M.fenetre and P.t_trauma and now - P.t_trauma > M.fenetre * (C.EchelleTemps or 1) then return end
    for _, inst in ipairs(P.blessures) do
      if MEDIC.EstActive(P, inst) then MEDIC.EffetsPonctuels(patient, P, id, inst, soignant) end
    end
  end)
  MEDIC.Modifie(P)
  hook.Run("MEDIC_Medicament", soignant, patient, id, pres, voie)
end

---------------------------------------------------------------------------
-- Bilan (examen clinique) : le serveur ne révèle que ce qu'un soignant observerait
---------------------------------------------------------------------------
local function arrondi(x, pas) return math.Round(x / pas) * pas end

local function signesZone(P, zone)
  local out = {}
  for _, inst in ipairs(P.blessures) do
    if MEDIC.EstActive(P, inst) and inst.zone == zone then
      local B = D.blessures[inst.blessure]
      local cote = inst.cote and (" (" .. L("cote_" .. inst.cote) .. ")") or ""
      for _, s in ipairs(B.signes) do out[#out + 1] = MEDIC.Signe(s) .. cote end
    end
  end
  return out
end

local function pupilles(P)
  local V = P.vit
  local dr = P.drap_medoc or {}
  if P.acr and CurTime() - P.acr.t0 > 60 then return L("pup_mydriase_bilat") end
  local eng = MEDIC.APlaie(P, "engagement", true)
  if eng then return L("pup_mydriase_uni", L("cote_" .. (eng.cote or "D"))) end
  if MEDIC.APlaie(P, "syndrome_cholinergique", true) or (dr.myosis or 0) >= 1 then return L("pup_myosis") end
  if (dr.mydriase or 0) >= 1 then return L("pup_mydriase_reac") end
  if MEDIC.APlaie(P, "trauma_oculaire", true) then return L("pup_oeil") end
  return L("pup_normales")
end

local function gcsDetail(g)
  g = math.Round(g)
  local y, v, m
  if g >= 15 then y, v, m = 4, 5, 6
  elseif g >= 13 then y, v, m = 4, g - 10, 6
  elseif g >= 9 then y, v, m = math.max(2, g - 9), math.max(1, math.min(4, g - 8)), 6 - math.max(0, 12 - g)
  else y, v, m = 1, math.max(1, g - 6), math.max(1, g - 2) end
  m = math.Clamp(g - y - v, 1, 6)
  return string.format("Y%d V%d M%d", y, v, m)
end

function MEDIC.Examiner(patient, ex, soignant)
  local P = MEDIC.Etat(patient)
  local V = P.vit
  local lignes = {}
  local function add(s) lignes[#lignes + 1] = s end
  local pouls = MEDIC.Rythmes[V.rythme] and MEDIC.Rythmes[V.rythme].pouls and not P.acr
  local titre = L("ex_" .. (ex:match("^zone_") and "zone" or ex))
  hook.Run("MEDIC_Examen", soignant, patient, ex)

  if ex == "conscience" then
    local g = math.Round(V.gcs)
    local avpu = (g >= 14 and "A") or (g >= 11 and "V") or (g >= 7 and "P") or "U"
    add(L("avpu_" .. avpu))
    add(L("gcs_val", g, gcsDetail(g)))
    if (P.drap_medoc or {}).halluc and P.drap_medoc.halluc > 0.3 then add(L("signe_dissocie")) end
    if g >= 9 and V.douleur >= 7 then add(L("signe_gemit")) end
  elseif ex == "va" then
    local any = false
    for _, id in ipairs({ "obstruction_va", "oedeme_laryngé", "brulure_va", "trauma_facial", "plaie_trachee", "fracture_larynx" }) do
      local inst = MEDIC.APlaie(P, id, true)
      if inst then any = true for _, s in ipairs(D.blessures[id].signes) do add(MEDIC.Signe(s)) end end
    end
    if MEDIC.ADispositif(P, "iot") then add(L("va_intube")) any = true end
    if not any then add(V.gcs <= 8 and L("va_libres_risque") or L("va_libres")) end
  elseif ex == "ventilation" then
    if P.acr or V.fr <= 1 then add(L("vent_absente"))
    else
      add(L("fr_val", math.max(0, math.Round(V.fr + math.random(-2, 2)))))
      if V.fr > 24 then add(L("vent_polypnee")) elseif V.fr < 10 then add(L("vent_bradypnee")) end
    end
    if V.spo2 < 85 then add(L("signe_cyanose")) end
    local s = signesZone(P, "thorax")
    if #s == 0 then add(L("auscult_normale")) else for _, x in ipairs(s) do add(x) end end
    if P.ventile then add(L("vent_assistee")) end
  elseif ex == "circulation" then
    if not pouls then add(L("pouls_absent"))
    elseif V.tas < 60 then add(L("pouls_carotidien", math.Round(V.fc + math.random(-4, 4))))
    elseif V.tas < 80 then add(L("pouls_femoral", math.Round(V.fc + math.random(-4, 4))))
    else add(L("pouls_radial", math.Round(V.fc + math.random(-4, 4)), V.fc > 100 and L("filant") or L("bien_frappe"))) end
    local trc = ((P.perte_pct or 0) > 20 or V.tas < 90) and L("trc_allonge") or L("trc_normal")
    add(trc)
    if (P.perte_pct or 0) > 15 then add(L("peau_pale")) end
    if (P.perte_pct or 0) > 30 then add(L("peau_marbree")) end
    local hem = 0
    for _, inst in ipairs(P.blessures) do
      if MEDIC.EstActive(P, inst) and inst.saigne then
        local B = D.blessures[inst.blessure]
        local deb = B.saignement * (inst.mods and inst.mods.ext or 1)
        local niveau = deb >= 150 and "hem_massive" or deb >= 50 and "hem_abondante" or "hem_minime"
        add(L(niveau, MEDIC.NomZone(inst.zone, inst.cote)))
        hem = hem + 1
      end
    end
    if hem == 0 then add(L("hem_aucune")) end
    if MEDIC.APlaie(P, "tamponnade", true) or MEDIC.APlaie(P, "pneumothorax_compressif", true) then add(L("signe_jugulaires")) end
  elseif ex == "neuro" then
    add(L("pupilles", pupilles(P)))
    add(L("gcs_val", math.Round(V.gcs), gcsDetail(V.gcs)))
    if P.flags and P.flags.paralysie then add(L("signe_paralysie"))
    elseif P.flags and P.flags.paralysie_possible then add(L("signe_paresthesies")) end
    for _, id in ipairs({ "tc_leger", "tc_grave", "hematome_extradural", "hematome_sous_dural", "engagement", "convulsions" }) do
      if MEDIC.APlaie(P, id, true) then for _, s in ipairs(D.blessures[id].signes) do add(MEDIC.Signe(s)) end end
    end
  elseif ex == "temperature" then
    add(L("temp_val", string.format("%.1f", V.temp)))
  elseif ex == "glycemie" then
    add(L("glyc_val", string.format("%.2f", 0.9 + (MEDIC.IdPatient(patient) % 30) / 100)))
  elseif ex == "douleur" then
    if V.gcs < 13 then add(L("eva_impossible")) else add(L("eva_val", math.Clamp(math.Round(V.douleur + math.random(-1, 1)), 0, 10))) end
  elseif ex == "brulures" then
    if (P.scb or 0) <= 0 then add(L("brul_aucune")) else add(L("brul_scb", math.Round(P.scb))) end
  elseif ex:match("^zone_") then
    local z = ex:sub(6)
    titre = L("ex_zone") .. " : " .. MEDIC.NomZone(z)
    local s = signesZone(P, z)
    if #s == 0 then add(L("zone_rien")) else for _, x in ipairs(s) do add(x) end end
    for _, d in pairs(P.dispositifs) do
      if d.zone == z then add(L("zone_dispo", MEDIC.NomTraitement(d.tx), d.h)) end
    end
  else
    return
  end
  table.insert(P.constats, 1, { h = MEDIC.Heure(), titre = titre, l = lignes, par = soignant:Nick() })
  while #P.constats > 30 do table.remove(P.constats) end
  MEDIC.Modifie(P)
end

MEDIC.Examens = { conscience = 3, va = 4, ventilation = 6, circulation = 6, neuro = 5, temperature = 4, glycemie = 6, douleur = 3, brulures = 5 }
for _, z in ipairs(MEDIC.Zones) do MEDIC.Examens["zone_" .. z] = 5 end

---------------------------------------------------------------------------
-- PNI (pression non invasive)
---------------------------------------------------------------------------
function MEDIC.LancerPNI(patient)
  local P = MEDIC.Etat(patient)
  if not MEDIC.ADispositif(P, "scope") or P.pni_fin then return end
  P.pni_fin = CurTime() + (C.PNIDuree or 18)
  MEDIC.Modifie(P)
end

timer.Create("MEDIC_PNI", 1, 0, function()
  local now = CurTime()
  for _, ply in ipairs(MEDIC.Patients()) do
    local P = ply.Medic
    if P and MEDIC.ADispositif(P, "scope") then
      if P.pni_fin and now >= P.pni_fin then
        P.pni_fin = nil
        local R = MEDIC.Rythmes[P.vit.rythme]
        if P.acr or not R or not R.pouls or P.vit.tas < 40 then
          P.pni = { err = true, h = MEDIC.Heure() }
        else
          local tas = math.Round(P.vit.tas + math.random(-3, 3))
          local tad = math.Round(P.vit.tad + math.random(-2, 2))
          P.pni = { tas = tas, tad = tad, tam = math.Round((tas + 2 * tad) / 3), h = MEDIC.Heure() }
        end
        P.pni_derniere = now
        MEDIC.Modifie(P)
      elseif not P.pni_fin and ((P.pni_auto and now - (P.pni_derniere or 0) >= (C.PNIAutoIntervalle or 180))
          or (P.pni_prochaine and now >= P.pni_prochaine)) then
        P.pni_prochaine = nil
        MEDIC.LancerPNI(ply)
      end
    end
  end
end)

---------------------------------------------------------------------------
-- Réception des actions
---------------------------------------------------------------------------
MEDIC.ACT = { GESTE = 1, MEDOC = 2, RETIRER = 3, EXAMEN = 4, DEFIB = 5, STOP = 6, PNI = 7, TRANSPORT = 8, PNI_AUTO = 9 }
local A = MEDIC.ACT

net.Receive("MEDIC_Action", function(_, ply)
  local typ = net.ReadUInt(4)
  local patient = MEDIC.PatientDe(net.ReadEntity())
  if (ply.MedicNetT or 0) > CurTime() then return end
  ply.MedicNetT = CurTime() + 0.15
  if not IsValid(patient) then return end

  if typ == A.GESTE then
    local tx = MEDIC.GesteIds[net.ReadUInt(8)]
    local zone = MEDIC.Zones[net.ReadUInt(3)]
    local c = net.ReadUInt(2)
    local cote = (c == 1 and "G") or (c == 2 and "D") or nil
    local G = tx and MEDIC.Gestes[tx]
    if not G then return end
    if G.zonefixe then zone = G.zonefixe cote = nil end
    if G.zone == nil and not G.zonefixe then zone, cote = nil, nil end
    if G.zone and not zone then return end
    if type(G.zone) == "table" and not table.HasValue(G.zone, zone) then return end
    if zone and not MEDIC.ZoneACote(zone) then cote = nil end
    local ok, err = MEDIC.PeutAgir(ply, patient, tx)
    if not ok then if err then MEDIC.Message(ply, err) end return end
    local P = MEDIC.Etat(patient)
    -- une action continue relancée = arrêt
    if G.continu and P.continus[MEDIC.Cle(tx, zone, cote)] then
      MEDIC.StopContinu(ply)
      return
    end
    if G.dispo and P.dispositifs[MEDIC.Cle(tx, zone, cote)] then MEDIC.Message(ply, "err_deja") return end
    local duree = C.DureeGestes[tx] or 5
    MEDIC.Lancer(ply, patient, duree, texteGeste(tx, zone, cote), function()
      if MEDIC.PeutAgir(ply, patient, tx) then MEDIC.AppliquerGeste(patient, tx, zone, cote, ply) end
    end, tx, zone and (zone .. (cote or "")) or nil)

  elseif typ == A.MEDOC then
    local id = MEDIC.MedicamentIds[net.ReadUInt(6)]
    local pres = net.ReadUInt(4)
    local voie = MEDIC.Voies[net.ReadUInt(4)]
    if not id or not voie then return end
    local ok, err = MEDIC.PeutAgir(ply, patient, id)
    if not ok then if err then MEDIC.Message(ply, err) end return end
    local duree = (voie == "IV" or voie == "IO") and 6 or 5
    MEDIC.Lancer(ply, patient, duree, MEDIC.NomTraitement(id), function()
      if MEDIC.PeutAgir(ply, patient, id) then MEDIC.Administrer(patient, id, pres, voie, ply) end
    end, "medoc_" .. voie)

  elseif typ == A.RETIRER then
    local cle = net.ReadString()
    local ok, err = MEDIC.PeutAgir(ply, patient, "retirer")
    if not ok then if err then MEDIC.Message(ply, err) end return end
    MEDIC.Lancer(ply, patient, C.DureeGestes.retirer or 3, L("act_retirer"), function()
      MEDIC.RetirerDispositif(patient, cle, ply)
    end, "retirer")

  elseif typ == A.EXAMEN then
    local ex = net.ReadString()
    if not MEDIC.Examens[ex] then return end
    local ok, err = MEDIC.PeutAgir(ply, patient, "bilan")
    if ply == patient then ok = false err = "err_auto" end
    if not ok then if err then MEDIC.Message(ply, err) end return end
    MEDIC.Lancer(ply, patient, MEDIC.Examens[ex], L("ex_" .. (ex:match("^zone_") and "zone" or ex)), function()
      MEDIC.Examiner(patient, ex, ply)
    end, "ex_" .. ex, ex:match("^zone_(.+)$"))

  elseif typ == A.DEFIB then
    local cmd = net.ReadUInt(3)
    local val = net.ReadUInt(9)
    local ok, err = MEDIC.PeutAgir(ply, patient, "defibrillation")
    if not ok then if err then MEDIC.Message(ply, err) end return end
    local P = MEDIC.Etat(patient)
    if not MEDIC.ADispositif(P, "electrodes_defib") then MEDIC.Message(ply, "err_electrodes") return end
    local caps = MEDIC.Capacites(ply) or {}
    local manuel = (caps["*"] and C.DefibSac ~= "dae") or caps.defib_manuel
    local F = P.defib
    if not manuel then F.mode = "dae" end
    if cmd == 1 then MEDIC.DefibAnalyse(patient, ply)
    elseif cmd == 2 and manuel and F.mode == "manuel" then MEDIC.DefibCharger(patient, val)
    elseif cmd == 3 then MEDIC.DefibChoc(patient, ply)
    elseif cmd == 4 then F.charge = 0 F.message = "defib_desarme" F.analyse = nil
    elseif cmd == 5 and manuel then F.mode = (F.mode == "dae") and "manuel" or "dae" F.charge = 0 F.analyse = nil F.message = nil
    elseif cmd == 6 and manuel then F.sync = not F.sync end
    MEDIC.Modifie(P)

  elseif typ == A.STOP then
    MEDIC.StopContinu(ply)
    if ply.MedicAction then finAction(ply, 0) end

  elseif typ == A.PNI or typ == A.PNI_AUTO then
    local ok = MEDIC.PeutAgir(ply, patient, "bilan")
    if not ok then return end
    if typ == A.PNI then MEDIC.LancerPNI(patient)
    else local P = MEDIC.Etat(patient) P.pni_auto = not P.pni_auto MEDIC.Modifie(P) end

  elseif typ == A.TRANSPORT then
    if patient == ply or ply:GetPos():Distance(MEDIC.PosPatient(patient)) > C.DistanceSoin + 40 then return end
    MEDIC.BasculerTransport(patient, ply)
  end
end)
