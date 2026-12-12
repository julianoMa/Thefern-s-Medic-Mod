--[[---------------------------------------------------------------------------
  Débriefing d'intervention.
  Chaque patient garde une chronologie de sa prise en charge (blessures, gestes,
  médicaments, examens, chocs, arrêt, RACS, ratés) et des repères de temps.
  À la fin (décès, passage au bloc, soin complet, réinitialisation) ou à la
  demande (medic_debrief, bouton du dossier), le serveur calcule les délais
  clés, les erreurs et un score, et l'envoie aux soignants qui sont intervenus.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local D = MEDIC.Data
local L = MEDIC.L

util.AddNetworkString("MEDIC_Debrief")

local function DB(patient, creer)
  local P = patient.Medic
  if not P then return end
  if not P.debrief and creer then
    P.debrief = { t0 = CurTime(), ev = {}, soignants = {}, reperes = {}, erreurs = {}, hemos = {}, qte = { ok = 0, rate = 0 } }
  end
  return P.debrief
end

local function ev(patient, typ, txt, soignant)
  local B = DB(patient, true)
  if not B then return end
  B.ev[#B.ev + 1] = { t = CurTime() - B.t0, typ = typ, txt = txt, par = IsValid(soignant) and soignant:Nick() or nil }
  if #B.ev > 250 then table.remove(B.ev, 1) end
  if IsValid(soignant) and soignant ~= patient then B.soignants[soignant] = true end
end

local function repere(B, k)
  if B and not B.reperes[k] then B.reperes[k] = CurTime() - B.t0 end
end

local function erreur(patient, cle, ...)
  local B = DB(patient, true)
  if not B then return end
  local txt = L(cle, ...)
  B.erreurs[#B.erreurs + 1] = txt
  ev(patient, "erreur", txt)
end

---------------------------------------------------------------------------
-- Collecte
---------------------------------------------------------------------------
hook.Add("MEDIC_BlessureAjoutee", "MEDIC_Debrief", function(p, inst)
  local B = DB(p, true)
  ev(p, "blessure", MEDIC.TexteInstance(inst))
  local Bl = D.blessures[inst.blessure]
  if Bl and Bl.saignement >= 50 and inst.zone ~= "global" then
    B.hemos[#B.hemos + 1] = { inst = inst, t = CurTime() - B.t0 }
  end
end)

hook.Add("MEDIC_BlessureGuerie", "MEDIC_Debrief", function(p, inst, raison)
  if DB(p) then ev(p, "gueri", L("db_gueri", MEDIC.TexteInstance(inst))) end
end)

hook.Add("MEDIC_ActionLancee", "MEDIC_Debrief", function(s, p)
  local B = DB(p, true)
  if B and s ~= p then B.soignants[s] = true repere(B, "contact") end
end)

hook.Add("MEDIC_Geste", "MEDIC_Debrief", function(s, p, tx, zone, cote)
  local B = DB(p, true)
  local nom = MEDIC.NomTraitement(tx) .. (zone and (" (" .. MEDIC.NomZone(zone, cote) .. ")") or "")
  ev(p, "geste", nom, s)
  if tx == "mce" and p.Medic.acr then repere(B, "mce") end
  if tx == "o2_mhc" or tx == "bavu" or tx == "iot" then repere(B, "o2") end
  if tx == "scope" or tx == "electrodes_defib" then repere(B, "monito") end
  if tx == "bloc" then timer.Simple(1, function() if IsValid(p) then MEDIC.Debriefer(p, "bloc") end end) end
end)

hook.Add("MEDIC_GesteEchoue", "MEDIC_Debrief", function(s, p, tx, err)
  ev(p, "echec", L("db_echec", MEDIC.NomTraitement(tx), L(err)), s)
end)

hook.Add("MEDIC_QTEResultat", "MEDIC_Debrief", function(s, p, cle, ok)
  local B = DB(p, true)
  if not B then return end
  if ok then B.qte.ok = B.qte.ok + 1 else B.qte.rate = B.qte.rate + 1 end
end)

hook.Add("MEDIC_GesteRate", "MEDIC_Debrief", function(s, p, cle)
  ev(p, "echec", L("db_qte_rate", s:GetNWString("MedicActNom", tostring(cle))), s)
end)

hook.Add("MEDIC_Examen", "MEDIC_Debrief", function(s, p, ex)
  local B = DB(p, true)
  ev(p, "examen", L("ex_" .. (ex:match("^zone_") and "zone" or ex)) .. (ex:match("^zone_(.+)$") and (" : " .. MEDIC.NomZone(ex:match("^zone_(.+)$"))) or ""), s)
  repere(B, "bilan")
end)

hook.Add("MEDIC_Medicament", "MEDIC_Debrief", function(s, p, id, pres, voie)
  local B = DB(p, true)
  local P = p.Medic
  ev(p, "medoc", MEDIC.NomTraitement(id) .. " " .. MEDIC.LabelPres(id, table.KeyFromValue(MEDIC.Pharmaco[id].presentations, pres) or 1):gsub("%s*%(.-%)", "") .. " " .. voie, s)
  local V = P.vit
  local R = MEDIC.Rythmes[V.rythme] or {}
  if id == "adrenaline" then
    if P.acr and pres.dose >= 1 then repere(B, "adre") end
    if not P.acr and pres.dose >= 1 and (voie == "IV" or voie == "IO") then erreur(p, "db_err_adre_pouls") end
  elseif id == "amiodarone" then
    if P.acr and not R.choquable then erreur(p, "db_err_amio") end
  elseif id == "morphine" then
    if (V.tas or 120) < 90 or (V.gcs or 15) < 13 or (V.spo2 or 98) < 90 then erreur(p, "db_err_morphine") end
  elseif id == "midazolam" and (V.tas or 120) < 90 and not P.acr then
    erreur(p, "db_err_hypnotique")
  elseif id == "naloxone" and not (P.medocActifs and P.medocActifs.morphine) then
    erreur(p, "db_err_naloxone")
  end
end)

hook.Add("MEDIC_Choc", "MEDIC_Debrief", function(s, p, joules, choquable)
  local B = DB(p, true)
  ev(p, "choc", L("db_choc", joules), s)
  if choquable then repere(B, "choc") else erreur(p, "db_err_choc") end
end)

hook.Add("MEDIC_ACR", "MEDIC_Debrief", function(p, rythme)
  local B = DB(p, true)
  B.acr = B.acr or { t = CurTime() - B.t0, rythme = rythme, choquable = (MEDIC.Rythmes[rythme] or {}).choquable }
  B.reperes.mce, B.reperes.choc, B.reperes.adre = nil, nil, nil
  ev(p, "acr", L("db_acr", rythme))
end)

hook.Add("MEDIC_RACS", "MEDIC_Debrief", function(p)
  local B = DB(p, true)
  B.racs = CurTime() - B.t0
  ev(p, "racs", L("db_racs"))
end)

hook.Add("MEDIC_Deces", "MEDIC_Debrief", function(p)
  local B = DB(p)
  if not B then return end
  ev(p, "deces", L("db_deces"))
  B.deces = true
  MEDIC.Debriefer(p, "deces")
end)

hook.Add("MEDIC_AvantReinit", "MEDIC_Debrief", function(p)
  local B = DB(p)
  if B and next(B.soignants) and not B.envoye then MEDIC.Debriefer(p, "fin") end
end)

-- Suivi continu : hémorragies contrôlées, désaturation
timer.Create("MEDIC_DebriefSuivi", 1, 0, function()
  for _, p in ipairs(MEDIC.Patients()) do
    local P = p.Medic
    local B = P and P.debrief
    if B then
      for _, h in ipairs(B.hemos) do
        if not h.fin and (not h.inst.saigne or h.inst.gueri) then
          h.fin = CurTime() - B.t0
          ev(p, "controle", L("db_hemo_ok", MEDIC.TexteInstance(h.inst)))
        end
      end
      if (P.vit.spo2 or 100) < 90 and not B.desat then B.desat = CurTime() - B.t0 end
      B.spo2min = math.min(B.spo2min or 100, P.vit.spo2 or 100)
    end
  end
end)

---------------------------------------------------------------------------
-- Calcul et envoi
---------------------------------------------------------------------------
local function note(points, max)
  if max <= 0 then return 100 end
  return math.Clamp(math.Round(points / max * 100), 0, 100)
end

function MEDIC.CalculerDebrief(p, raison)
  local B = DB(p)
  if not B then return end
  local P = p.Medic
  local pts, max = 0, 0
  local lignes = {}
  local function critere(txt, gagne, total)
    pts, max = pts + gagne, max + total
    lignes[#lignes + 1] = { txt = txt, p = gagne, m = total }
  end
  local function delai(k, bon, moyen)
    local v = B.reperes[k]
    if not v then return nil, "mauvais" end
    return v, (v <= bon and "bon") or (v <= moyen and "moyen") or "mauvais"
  end
  local kpis = {}

  -- premier contact
  local v, e = delai("contact", 60, 180)
  kpis[#kpis + 1] = { k = "db_kpi_contact", v = v, e = e }
  critere(L("db_c_contact"), e == "bon" and 10 or e == "moyen" and 5 or 0, 10)

  -- bilan
  v, e = delai("bilan", 90, 240)
  kpis[#kpis + 1] = { k = "db_kpi_bilan", v = v, e = e }
  critere(L("db_c_bilan"), e == "bon" and 10 or e == "moyen" and 5 or 0, 10)

  -- hémorragies
  for _, h in ipairs(B.hemos) do
    local d = h.fin and (h.fin - h.t)
    local g = (d and d <= 60 and 20) or (d and d <= 150 and 10) or (d and 4) or 0
    critere(L("db_c_hemo", MEDIC.TexteInstance(h.inst)) .. (d and (" : " .. math.Round(d) .. " s") or (" : " .. L("db_non_controlee"))), g, 20)
    kpis[#kpis + 1] = { k = "db_kpi_hemo", v = d, e = (g >= 20 and "bon") or (g >= 10 and "moyen") or "mauvais" }
  end

  -- oxygène si désaturation
  if B.desat then
    local o2 = B.reperes.o2
    local d = o2 and math.max(0, o2 - B.desat)
    critere(L("db_c_o2"), (d and d <= 90 and 10) or (d and 5) or 0, 10)
  end

  -- arrêt cardiaque
  if B.acr then
    local t0 = B.acr.t
    local m = B.reperes.mce and (B.reperes.mce - t0)
    kpis[#kpis + 1] = { k = "db_kpi_mce", v = m, e = (m and m <= 30 and "bon") or (m and m <= 60 and "moyen") or "mauvais" }
    critere(L("db_c_mce"), (m and m <= 30 and 20) or (m and m <= 60 and 10) or (m and 4) or 0, 20)
    if B.acr.choquable then
      local c = B.reperes.choc and (B.reperes.choc - t0)
      kpis[#kpis + 1] = { k = "db_kpi_choc", v = c, e = (c and c <= 120 and "bon") or (c and c <= 240 and "moyen") or "mauvais" }
      critere(L("db_c_choc"), (c and c <= 120 and 20) or (c and c <= 240 and 10) or (c and 4) or 0, 20)
    else
      local a = B.reperes.adre and (B.reperes.adre - t0)
      kpis[#kpis + 1] = { k = "db_kpi_adre", v = a, e = (a and a <= 300 and "bon") or (a and a <= 480 and "moyen") or "mauvais" }
      critere(L("db_c_adre"), (a and a <= 300 and 15) or (a and a <= 480 and 8) or 0, 15)
    end
    critere(L("db_c_racs"), B.racs and 20 or 0, 20)
  end

  -- issue
  local vivant = MEDIC.EnVie(p) and not B.deces and not P.acr
  critere(L(vivant and "db_c_vivant" or "db_c_mort"), vivant and 20 or 0, 20)

  -- erreurs et ratés
  for _, x in ipairs(B.erreurs) do pts = pts - 8 lignes[#lignes + 1] = { txt = x, p = -8 } end
  if B.qte.rate > 0 then
    local pen = math.min(10, B.qte.rate)
    pts = pts - pen
    lignes[#lignes + 1] = { txt = L("db_c_qte", B.qte.rate, B.qte.ok + B.qte.rate), p = -pen }
  end

  local score = note(pts, max)
  local soignants = {}
  for s in pairs(B.soignants) do if IsValid(s) then soignants[#soignants + 1] = s:Nick() end end
  return {
    nom = MEDIC.Nom(p), raison = raison, duree = math.Round(CurTime() - B.t0), score = score,
    mention = (score >= 85 and "A") or (score >= 70 and "B") or (score >= 50 and "C") or "D",
    issue = (B.deces and "deces") or (P.acr and "acr") or (raison == "bloc" and "bloc") or "vivant",
    kpis = kpis, lignes = lignes, ev = B.ev, soignants = soignants, spo2min = B.spo2min,
  }
end

local function envoyer(ply, data)
  local json = util.TableToJSON(data)
  local z = util.Compress(json)
  net.Start("MEDIC_Debrief")
  net.WriteUInt(#z, 16)
  net.WriteData(z, #z)
  net.Send(ply)
end

function MEDIC.Debriefer(p, raison)
  local B = DB(p)
  if not B or B.envoye then return end
  if C.Debriefing == false then return end
  local data = MEDIC.CalculerDebrief(p, raison)
  if not data then return end
  B.envoye = true
  for s in pairs(B.soignants) do if IsValid(s) then envoyer(s, data) end end
  if p:IsPlayer() and C.DebriefVictime then envoyer(p, data) end
  hook.Run("MEDIC_DebriefTermine", p, data)
end

-- À la demande : patient visé, ou le dernier patient suivi
concommand.Add("medic_debrief", function(ply)
  if not IsValid(ply) then return end
  local tr = ply:GetEyeTrace()
  local p = MEDIC.PatientDe(tr.Entity)
  if not IsValid(p) or not DB(p) then p = ply.MedicFiche end
  if not IsValid(p) or not DB(p) then MEDIC.Message(ply, "db_rien") return end
  local data = MEDIC.CalculerDebrief(p, "encours")
  if data then envoyer(ply, data) end
end)
