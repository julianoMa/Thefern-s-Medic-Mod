--[[---------------------------------------------------------------------------
  Interaction en jeu, sans curseur :
  - Viser une partie du corps du patient la met en surbrillance et affiche ce
    qu'on y voit (saignement, matériel posé).
  - Clic gauche : roue des gestes de cette zone. Clic droit : roue du patient
    (bilan, gestes globaux, médicaments, moniteur, écho...). R : dossier complet.
  - Dans la roue : bouger la souris vers un secteur, clic gauche pour choisir,
    clic droit pour revenir. Les touches 1 à 8 choisissent aussi.
  - Les résultats des examens s'affichent en cartes à droite de l'écran.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local COUL = {
  fond = Color(14, 16, 20, 225), secteur = Color(38, 42, 50, 235), survol = Color(70, 130, 230, 245),
  vert = Color(40, 120, 75, 240), vertSurvol = Color(60, 170, 100, 250), rouge = Color(140, 45, 45, 240),
  bleu = Color(40, 80, 150, 240), off = Color(28, 30, 34, 200), texte = Color(240, 240, 240), gris = Color(150, 155, 165),
  jaune = Color(255, 205, 70), sang = Color(220, 40, 40),
}

local function peut(cap)
  local c = MEDIC.CapacitesLocales and MEDIC.CapacitesLocales() or { ["*"] = true }
  return c["*"] or c[cap]
end
local function occupe() return LocalPlayer():GetNWFloat("MedicActFin", 0) > CurTime() end

local function corps(p)
  if not IsValid(p) then return nil end
  if p:IsPlayer() then
    local r = p:GetNWEntity("MedicRagdoll")
    if IsValid(r) then return r end
  end
  return p
end
MEDIC.CorpsVisible = corps

---------------------------------------------------------------------------
-- Zone visée : point de référence du squelette le plus proche de l'impact
---------------------------------------------------------------------------
local REF = {
  { z = "tete", b = { "ValveBiped.Bip01_Head1" } },
  { z = "cou", b = { "ValveBiped.Bip01_Neck1" } },
  { z = "thorax", c = "D", b = { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_R_UpperArm" }, f = 0.45 },
  { z = "thorax", c = "G", b = { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_L_UpperArm" }, f = 0.45 },
  { z = "abdomen", b = { "ValveBiped.Bip01_Spine", "ValveBiped.Bip01_Spine1" }, f = 0.5 },
  { z = "bassin", b = { "ValveBiped.Bip01_Pelvis" } },
  { z = "bras", c = "D", b = { "ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_R_Forearm" }, f = 0.5 },
  { z = "bras", c = "D", b = { "ValveBiped.Bip01_R_Forearm" } },
  { z = "bras", c = "D", b = { "ValveBiped.Bip01_R_Hand" } },
  { z = "bras", c = "G", b = { "ValveBiped.Bip01_L_UpperArm", "ValveBiped.Bip01_L_Forearm" }, f = 0.5 },
  { z = "bras", c = "G", b = { "ValveBiped.Bip01_L_Forearm" } },
  { z = "bras", c = "G", b = { "ValveBiped.Bip01_L_Hand" } },
  { z = "jambe", c = "D", b = { "ValveBiped.Bip01_R_Thigh", "ValveBiped.Bip01_R_Calf" }, f = 0.5 },
  { z = "jambe", c = "D", b = { "ValveBiped.Bip01_R_Calf" } },
  { z = "jambe", c = "D", b = { "ValveBiped.Bip01_R_Foot" } },
  { z = "jambe", c = "G", b = { "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_L_Calf" }, f = 0.5 },
  { z = "jambe", c = "G", b = { "ValveBiped.Bip01_L_Calf" } },
  { z = "jambe", c = "G", b = { "ValveBiped.Bip01_L_Foot" } },
}

local function posOs(ent, nom)
  local id = ent:LookupBone(nom)
  if not id then return end
  local m = ent:GetBoneMatrix(id)
  if m then return m:GetTranslation() end
end

-- Position monde d'une zone sur un corps (utilisée aussi par les props)
function MEDIC.PosZone(ent, zone, cote)
  for _, r in ipairs(REF) do
    if r.z == zone and (cote == nil or r.c == nil or r.c == cote) then
      local a = posOs(ent, r.b[1])
      if a and r.b[2] then
        local b = posOs(ent, r.b[2])
        if b then a = LerpVector(r.f or 0.5, a, b) end
      end
      if a then return a end
    end
  end
end

local vise = { t = 0 }
function MEDIC.Vise()
  if vise.t == FrameNumber() then return vise.patient, vise.ent, vise.zone, vise.cote, vise.pos end
  vise.t = FrameNumber()
  vise.patient, vise.ent, vise.zone, vise.cote, vise.pos = nil, nil, nil, nil, nil
  local ply = LocalPlayer()
  local dep = ply:EyePos()
  local tr = util.TraceLine({ start = dep, endpos = dep + ply:GetAimVector() * (C.DistanceSoin + 30), filter = ply, mask = MASK_SHOT })
  local e = tr.Entity
  local p = MEDIC.PatientDe(e)
  if not IsValid(p) or not MEDIC.EnVie(p) then return end
  local meilleur, dmin
  for _, r in ipairs(REF) do
    local a = posOs(e, r.b[1])
    if a and r.b[2] then
      local b = posOs(e, r.b[2])
      if b then a = LerpVector(r.f or 0.5, a, b) end
    end
    if a then
      local d = a:DistToSqr(tr.HitPos)
      if not dmin or d < dmin then dmin, meilleur = d, { r = r, pos = a } end
    end
  end
  vise.patient, vise.ent = p, e
  if meilleur then
    vise.zone, vise.cote, vise.pos = meilleur.r.z, meilleur.r.c, meilleur.pos
  else
    -- modèle sans squelette humain : zone selon la hauteur de l'impact
    local h = (tr.HitPos.z - e:GetPos().z) / math.max(e:OBBMaxs().z, 1)
    vise.zone = h > 0.85 and "tete" or h > 0.6 and "thorax" or h > 0.45 and "abdomen" or "jambe"
    vise.pos = tr.HitPos
  end
  return vise.patient, vise.ent, vise.zone, vise.cote, vise.pos
end

---------------------------------------------------------------------------
-- Actions envoyées au serveur
---------------------------------------------------------------------------
local MONITO = { scope = true, electrodes_defib = true, capno = true, sonde_temp = true, bloc = true }

local function gesteDispoSur(G, zone)
  if zone == nil then return G.zone == nil and not G.zonefixe end
  if G.zonefixe then return G.zonefixe == zone end
  if G.zone == "choix" then return true end
  return type(G.zone) == "table" and table.HasValue(G.zone, zone)
end
local function fiche(p) return (MEDIC.FichePatient == p and MEDIC.Fiche) or {} end
local function enPlace(p, tx, zone, cote)
  for _, d in ipairs(fiche(p).disp or {}) do
    if d.tx == tx and (zone == nil or d.z == zone) and (cote == nil or d.c == nil or d.c == cote) then return d end
  end
end
local function enCours(p, tx)
  for _, c in ipairs(fiche(p).cont or {}) do if c.tx == tx then return c end end
end
local function abordPose(p)
  for _, d in ipairs(fiche(p).disp or {}) do if d.tx == "vvp" or d.tx == "vio" then return d.tx end end
end
MEDIC.EnPlace, MEDIC.AbordPose = enPlace, abordPose

local function envoyerGeste(patient, id, zone, cote)
  MEDIC.Action(MEDIC.ACT.GESTE, patient, function()
    net.WriteUInt(MEDIC.GesteIdx[id], 8)
    net.WriteUInt(MEDIC.ZoneIdx[zone or ""] or 0, 3)
    net.WriteUInt(cote == "G" and 1 or cote == "D" and 2 or 0, 2)
  end)
end
local function retirer(patient, cle) MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString(cle) end) end
local function examen(patient, id) MEDIC.Action(MEDIC.ACT.EXAMEN, patient, function() net.WriteString(id) end) end
MEDIC.EnvoyerGeste, MEDIC.EnvoyerRetrait = envoyerGeste, retirer

local function note(id)
  if (C.Langue or "fr") ~= "fr" then return nil end -- notes des données en français seulement
  local t = MEDIC.Data.traitements[id]
  return t and t.note ~= "" and t.note or nil
end

---------------------------------------------------------------------------
-- Contenu des roues
---------------------------------------------------------------------------
local ROUES = {}

local function itemsGestes(items, p, zone, cote)
  local ids = {}
  for id, G in pairs(MEDIC.Gestes) do
    if not MONITO[id] and gesteDispoSur(G, zone) and peut(id) and not (p == LocalPlayer() and not C.AutoSoin[id]) then ids[#ids + 1] = id end
  end
  table.sort(ids, function(a, b)
    local ca, cb = MEDIC.Gestes[a].cat, MEDIC.Gestes[b].cat
    if ca ~= cb then return (table.KeyFromValue(MEDIC.CategoriesGestes, ca) or 0) < (table.KeyFromValue(MEDIC.CategoriesGestes, cb) or 0) end
    return MEDIC.NomTraitement(a) < MEDIC.NomTraitement(b)
  end)
  for _, id in ipairs(ids) do
    local G = MEDIC.Gestes[id]
    local z = G.zonefixe or zone
    local c = (z and MEDIC.ZoneACote(z)) and cote or nil
    local d = G.dispo and enPlace(p, id, z, c)
    local en = G.continu and enCours(p, id)
    if d then
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = L("retirer"), style = "vert", desc = L("roue_pose_par", d.par or "?", d.h or ""), fn = function() retirer(p, d.k) end }
    elseif en then
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = L("arreter"), style = "vert", fn = function() envoyerGeste(p, id, z, c) end }
    else
      items[#items + 1] = { t = MEDIC.NomTraitement(id), desc = note(id), fn = function() envoyerGeste(p, id, z, c) end }
    end
  end
end

ROUES.zone = function(p, a)
  local items = {}
  if p ~= LocalPlayer() then
    items[1] = { t = L("roue_examiner"), style = "bleu", desc = L("examiner_zone", MEDIC.NomZone(a.zone, a.cote)), fn = function() examen(p, "zone_" .. a.zone) end }
  end
  itemsGestes(items, p, a.zone, a.cote)
  return items
end

local CAT_MEDOCS = {
  { "medcat_acr", { "adrenaline", "amiodarone", "atropine", "calcium", "bicarbonate", "noradrenaline" } },
  { "medcat_douleur", { "morphine", "ketamine", "paracetamol", "meopa" } },
  { "medcat_iot", { "etomidate", "suxamethonium", "midazolam", "ketamine" } },
  { "medcat_antidotes", { "naloxone", "flumazenil", "atropine", "pralidoxime", "hydroxocobalamine" } },
  { "medcat_remplissage", { "remplissage", "transfusion", "acide_tranexamique" } },
}

ROUES.doses = function(p, a)
  local items = {}
  local M = MEDIC.Pharmaco[a.medoc]
  local abord = abordPose(p)
  for i, pr in ipairs(M.presentations) do
    for _, v in ipairs(pr.voies) do
      local besoin = MEDIC.VoiesVasculaires[v] and not abord
      items[#items + 1] = { t = MEDIC.LabelPres(a.medoc, i):gsub("%s*%(.-%)", ""), d = v, off = besoin, desc = besoin and L("abord_aucun") or MEDIC.LabelPres(a.medoc, i),
        fn = function()
          MEDIC.Action(MEDIC.ACT.MEDOC, p, function()
            net.WriteUInt(MEDIC.MedicamentIdx[a.medoc], 6) net.WriteUInt(i, 4) net.WriteUInt(MEDIC.VoieIdx[v], 4)
          end)
        end }
    end
  end
  return items
end

local function itemMedoc(p, id)
  return { t = MEDIC.NomTraitement(id), d = "›", desc = MEDIC.IndicMedoc(id), sous = "doses", args = { medoc = id } }
end

ROUES.medocsCat = function(p, a)
  local items = {}
  for _, id in ipairs(a.liste) do if MEDIC.Pharmaco[id] and peut(id) then items[#items + 1] = itemMedoc(p, id) end end
  return items
end

ROUES.medocs = function(p)
  local items = {}
  local vus = {}
  for _, c in ipairs(CAT_MEDOCS) do
    local liste = {}
    for _, id in ipairs(c[2]) do if MEDIC.Pharmaco[id] and peut(id) then liste[#liste + 1] = id vus[id] = true end end
    if #liste > 0 then items[#items + 1] = { t = L(c[1]), d = "›", sous = "medocsCat", args = { liste = liste } } end
  end
  local autres = {}
  for _, id in ipairs(MEDIC.MedicamentIds) do if not vus[id] and peut(id) then autres[#autres + 1] = id end end
  table.sort(autres)
  if #autres > 0 then items[#items + 1] = { t = L("medcat_divers"), d = "›", sous = "medocsCat", args = { liste = autres } } end
  local abord = abordPose(p)
  items.info = abord and L("abord_ok", MEDIC.NomTraitement(abord)) or L("abord_aucun")
  return items
end

ROUES.bilan = function(p)
  local items = {}
  local ordre = { { "conscience", "A" }, { "va", "A" }, { "ventilation", "B" }, { "circulation", "C" }, { "neuro", "D" },
    { "douleur", "D" }, { "temperature", "E" }, { "glycemie", "E" }, { "brulures", "E" } }
  for _, o in ipairs(ordre) do
    items[#items + 1] = { t = L("ex_" .. o[1]), d = o[2], fn = function() examen(p, o[1]) end }
  end
  return items
end

ROUES.global = function(p)
  local items = {}
  itemsGestes(items, p, nil, nil)
  local f = fiche(p)
  for _, s in ipairs(f.pse or {}) do
    items[#items + 1] = { t = "PSE " .. MEDIC.NomTraitement(s.id), d = L("arreter"), style = "vert", fn = function() retirer(p, "pse:" .. s.id) end }
  end
  return items
end

ROUES.moniteur = function(p)
  local items = {}
  for _, id in ipairs({ "scope", "electrodes_defib", "capno", "sonde_temp" }) do
    if peut(id) then
      local d = enPlace(p, id)
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = d and L("retirer") or nil, style = d and "vert" or nil,
        fn = function() if d then retirer(p, d.k) else envoyerGeste(p, id) end end }
    end
  end
  -- défibrillation directement depuis la roue
  local F = fiche(p).defib
  if enPlace(p, "electrodes_defib") and F and peut("defibrillation") then
    local function defib(c, v) MEDIC.Action(MEDIC.ACT.DEFIB, p, function() net.WriteUInt(c, 3) net.WriteUInt(v or 0, 9) end) end
    items[#items + 1] = { t = L("roue_analyser"), style = "bleu", desc = L("roue_analyser_desc"), fn = function() defib(1) end }
    if F.mode == "manuel" then
      items[#items + 1] = { t = L("roue_charger", 200), desc = L("roue_charger_desc"), fn = function() defib(2, 200) end }
    end
    items[#items + 1] = { t = L("roue_choc"), style = (F.ch or 0) > 0 and "rouge" or nil, off = (F.ch or 0) <= 0,
      desc = (F.ch or 0) > 0 and L("roue_choc_pret", F.ch) or L("roue_choc_desc"), fn = function() defib(3) surface.PlaySound("medic/choc.wav") end }
    if F.msg then items.info = L(F.msg) end
  end
  items[#items + 1] = { t = L("roue_ecran"), style = "bleu", desc = L("roue_ecran_desc"), fn = function() MEDIC.OuvrirDossier(p, "scope") end }
  items[#items + 1] = { t = L("pni_mesurer"), fn = function() MEDIC.Action(MEDIC.ACT.PNI, p) end }
  items[#items + 1] = { t = L("pni_auto"), style = fiche(p).pni_auto and "vert" or nil, fn = function() MEDIC.Action(MEDIC.ACT.PNI_AUTO, p) end }
  items[#items + 1] = { t = L("epingler"), style = (MEDIC.Epingle == p) and "vert" or nil, fn = function()
    MEDIC.Epingle = (MEDIC.Epingle == p) and nil or p
  end }
  return items
end

ROUES.echo = function(p)
  local items = { { t = "eFAST", style = "bleu", fn = function() MEDIC.Imaging.Request(p, "echo", { "thorax", "abdomen", "bassin" }) end } }
  for _, z in ipairs(MEDIC.Zones) do
    items[#items + 1] = { t = MEDIC.NomZone(z), fn = function() MEDIC.Imaging.Request(p, "echo", { z }) end }
  end
  return items
end

-- Soi-même : choisir la zone dans la roue
ROUES.zones = function(p)
  local items = {}
  for _, z in ipairs(MEDIC.Zones) do
    if MEDIC.ZoneACote(z) and z ~= "thorax" then
      items[#items + 1] = { t = MEDIC.NomZone(z, "G"), d = "›", sous = "zone", args = { zone = z, cote = "G" } }
      items[#items + 1] = { t = MEDIC.NomZone(z, "D"), d = "›", sous = "zone", args = { zone = z, cote = "D" } }
    else
      items[#items + 1] = { t = MEDIC.NomZone(z), d = "›", sous = "zone", args = { zone = z } }
    end
  end
  return items
end

ROUES.patient = function(p)
  local items = {}
  local soi = p == LocalPlayer()
  if soi then items[#items + 1] = { t = L("roue_zones"), d = "›", sous = "zones" } end
  if not soi then items[#items + 1] = { t = L("flot_bilan"), d = "›", sous = "bilan" } end
  items[#items + 1] = { t = L("gestes_global"), d = "›", sous = "global" }
  items[#items + 1] = { t = L("flot_medocs"), d = "›", sous = "medocs" }
  if not soi then items[#items + 1] = { t = L("flot_moniteur"), d = "›", sous = "moniteur" } end
  if not soi and peut("echo") then items[#items + 1] = { t = L("flot_echo"), d = "›", sous = "echo" } end
  items[#items + 1] = { t = L("flot_dossier"), style = "bleu", fn = function() MEDIC.OuvrirDossier(p) end }
  if not soi then items[#items + 1] = { t = L("db_titre"), desc = L("db_desc"), fn = function() RunConsoleCommand("medic_debrief") end } end
  if not soi then items[#items + 1] = { t = L("transporter"), fn = function() MEDIC.Action(MEDIC.ACT.TRANSPORT, p) end } end
  return items
end

local TITRES = { bilan = "flot_bilan", global = "gestes_global", medocs = "flot_medocs", moniteur = "flot_moniteur", echo = "flot_echo", zones = "roue_zones" }

---------------------------------------------------------------------------
-- Roue
---------------------------------------------------------------------------
local R
local PARPAGE = 8
function MEDIC.RoueOuverte() return R ~= nil end
function MEDIC.FermerRoue() R = nil end

local function niveau() return R.pile[#R.pile] end

local function ouvrir(patient, nom, args, titre)
  if not IsValid(patient) then return end
  if occupe() then MEDIC.Notifier(L("err_occupe"), COUL.jaune) return end
  if MEDIC.Abonner then MEDIC.Abonner(patient) end
  R = { patient = patient, pile = { { nom = nom, args = args or {}, titre = titre, page = 1 } }, t0 = RealTime() }
  MEDIC.RecentrerSouris(240, 240)
  surface.PlaySound("buttons/lightswitch2.wav")
end

local function descendre(nom, args, titre)
  table.insert(R.pile, { nom = nom, args = args or {}, titre = titre, page = 1 })
  MEDIC.RecentrerSouris(240, 240)
  surface.PlaySound("buttons/lightswitch2.wav")
end

local function remonter()
  if #R.pile <= 1 then R = nil return end
  table.remove(R.pile)
  MEDIC.RecentrerSouris(240, 240)
  surface.PlaySound("buttons/combine_button7.wav")
end

-- Éléments de la page courante (avec "Suite" si besoin)
local function elements()
  local n = niveau()
  local tous = ROUES[n.nom](R.patient, n.args) or {}
  local info = tous.info
  if #tous <= PARPAGE then return tous, info end
  local parPage = PARPAGE - 1
  local pages = math.ceil(#tous / parPage)
  if n.page > pages then n.page = 1 end
  local out = {}
  for i = (n.page - 1) * parPage + 1, math.min(#tous, n.page * parPage) do out[#out + 1] = tous[i] end
  out[#out + 1] = { t = L("roue_suite"), d = n.page .. "/" .. pages, style = "bleu", suite = true }
  return out, info
end

local function activer(it)
  if not it then return end
  if it.off then surface.PlaySound("buttons/button10.wav") return end
  if it.suite then niveau().page = niveau().page + 1 MEDIC.RecentrerSouris(240, 240) return end
  if it.sous then descendre(it.sous, it.args, it.t) return end
  if it.fn then
    local p = R.patient
    R = nil
    it.fn(p)
    surface.PlaySound("buttons/button14.wav")
  end
end

local survol, elems
function MEDIC.RoueClic(bouton, appui)
  if not R or not appui then return end
  if bouton == MOUSE_RIGHT then remonter() return end
  if survol then activer(elems[survol]) else remonter() end
end
function MEDIC.RoueChoisir(n)
  if not R then return end
  local e = elements()
  activer(e[n])
end

function MEDIC.OuvrirRoueZone()
  local p, _, zone, cote = MEDIC.Vise()
  if not IsValid(p) or not zone then return false end
  if not MEDIC.ZoneACote(zone) then cote = nil end
  ouvrir(p, "zone", { zone = zone, cote = cote }, MEDIC.NomZone(zone, cote))
  return true
end

function MEDIC.OuvrirRouePatient()
  local p = MEDIC.Vise()
  if not IsValid(p) then p = LocalPlayer() end
  ouvrir(p, "patient", {}, MEDIC.Nom(p))
end

function MEDIC.OuvrirDossierVise()
  local p = MEDIC.Vise()
  MEDIC.OuvrirDossier(IsValid(p) and p or LocalPlayer())
end

-- Le dossier, la console (medic_fiche) et l'ancien message serveur ouvrent le dossier complet
MEDIC.OuvrirMenu = function(ent) MEDIC.OuvrirDossier(ent) end

---------------------------------------------------------------------------
-- Dessin de la roue
---------------------------------------------------------------------------
local cacheTexte = {}
local function envelopper(txt, police, largeur)
  local k = police .. largeur .. txt
  if cacheTexte[k] then return cacheTexte[k] end
  surface.SetFont(police)
  local lignes, cur = {}, ""
  for mot in txt:gmatch("%S+") do
    local essai = cur == "" and mot or (cur .. " " .. mot)
    if surface.GetTextSize(essai) > largeur and cur ~= "" then lignes[#lignes + 1] = cur cur = mot else cur = essai end
  end
  if cur ~= "" then lignes[#lignes + 1] = cur end
  cacheTexte[k] = lignes
  if table.Count(cacheTexte) > 500 then cacheTexte = {} end
  return lignes
end
MEDIC.Envelopper = envelopper

local function secteur(cx, cy, r0, r1, a0, a1, col)
  surface.SetDrawColor(col)
  draw.NoTexture()
  local pas = math.max(2, math.ceil((a1 - a0) / 6))
  for i = 0, pas - 1 do
    local u0 = math.rad(a0 + (a1 - a0) * i / pas)
    local u1 = math.rad(a0 + (a1 - a0) * (i + 1) / pas)
    surface.DrawPoly({
      { x = cx + math.cos(u0) * r0, y = cy + math.sin(u0) * r0 },
      { x = cx + math.cos(u0) * r1, y = cy + math.sin(u0) * r1 },
      { x = cx + math.cos(u1) * r1, y = cy + math.sin(u1) * r1 },
      { x = cx + math.cos(u1) * r0, y = cy + math.sin(u1) * r0 },
    })
  end
end

local function disque(cx, cy, r, col)
  surface.SetDrawColor(col)
  draw.NoTexture()
  local pts = {}
  for i = 0, 31 do
    local u = math.rad(i * 360 / 32)
    pts[#pts + 1] = { x = cx + math.cos(u) * r, y = cy + math.sin(u) * r }
  end
  surface.DrawPoly(pts)
end
MEDIC.Disque = disque

local dernierSurvol
local function dessinerRoue()
  local cx, cy = ScrW() / 2, ScrH() / 2
  local S = MEDIC.Saisie
  local info
  elems, info = elements()
  local n = math.max(#elems, 1)
  local pasA = 360 / n
  local r0, r1 = 90, 250
  local dx, dy = S.x, S.y
  local dist = math.sqrt(dx * dx + dy * dy)
  survol = nil
  if dist > 45 and #elems > 0 then
    local ang = (math.deg(math.atan2(dy, dx)) + 90 + pasA / 2) % 360
    survol = math.floor(ang / pasA) + 1
  end
  if survol ~= dernierSurvol then
    if survol then surface.PlaySound("ui/buttonrollover.wav") end
    dernierSurvol = survol
  end
  local ouv = math.Clamp((RealTime() - R.t0) * 8, 0, 1)
  r1 = r0 + (r1 - r0) * ouv

  disque(cx, cy, r1 + 14, Color(0, 0, 0, 120))
  for i, it in ipairs(elems) do
    local a0 = -90 - pasA / 2 + (i - 1) * pasA + 1.2
    local a1 = a0 + pasA - 2.4
    local hov = i == survol
    local col = COUL.secteur
    if it.off then col = COUL.off
    elseif it.style == "vert" then col = hov and COUL.vertSurvol or COUL.vert
    elseif it.style == "bleu" then col = hov and COUL.survol or COUL.bleu
    elseif it.style == "rouge" then col = COUL.rouge
    elseif hov then col = COUL.survol end
    secteur(cx, cy, r0, r1 + (hov and 10 or 0), a0, a1, col)
    local am = math.rad((a0 + a1) / 2)
    local rm = (r0 + r1) / 2 + 6
    local lx, ly = cx + math.cos(am) * rm, cy + math.sin(am) * rm
    local lignes = envelopper(it.t, "MedicPetit", math.min(150, 2 * math.pi * rm / n - 16))
    local h = #lignes * 15 + (it.d and 14 or 0)
    for j, l in ipairs(lignes) do
      draw.SimpleText(l, "MedicPetit", lx, ly - h / 2 + (j - 1) * 15, it.off and COUL.gris or COUL.texte, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
    if it.d then draw.SimpleText(it.d, "MedicPetit", lx, ly + h / 2 - 14, COUL.jaune, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP) end
    if i <= 9 then
      local rn = r1 - 12
      draw.SimpleText(tostring(i), "MedicPetit", cx + math.cos(am) * rn, cy + math.sin(am) * rn, Color(255, 255, 255, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
  end
  -- centre : titre + description de l'élément survolé
  disque(cx, cy, r0 - 6, Color(10, 12, 16, 240))
  local titre = niveau().titre or (TITRES[niveau().nom] and L(TITRES[niveau().nom])) or ""
  local ht = survol and elems[survol] and (elems[survol].desc or elems[survol].t) or (#R.pile > 1 and L("roue_retour") or L("roue_fermer"))
  local lt = envelopper(titre, "MedicNormal", 150)
  local ld = envelopper(ht, "MedicPetit", 150)
  while #ld > 4 do table.remove(ld) end
  local y = cy - (#lt * 18 + #ld * 14) / 2
  for _, l in ipairs(lt) do draw.SimpleText(l, "MedicNormal", cx, y, COUL.jaune, TEXT_ALIGN_CENTER) y = y + 18 end
  for _, l in ipairs(ld) do draw.SimpleText(l, "MedicPetit", cx, y, COUL.gris, TEXT_ALIGN_CENTER) y = y + 14 end
  -- fil d'Ariane, info et aide
  local fil = {}
  for _, nv in ipairs(R.pile) do fil[#fil + 1] = nv.titre or (TITRES[nv.nom] and L(TITRES[nv.nom])) or "" end
  draw.SimpleTextOutlined(MEDIC.Nom(R.patient) .. "  ›  " .. table.concat(fil, "  ›  "), "MedicMoyen", cx, cy - r1 - 40, COUL.texte, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
  if info then draw.SimpleTextOutlined(info, "MedicPetit", cx, cy - r1 - 18, COUL.jaune, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220)) end
  draw.SimpleTextOutlined(L("roue_aide"), "MedicPetit", cx, cy + r1 + 30, COUL.gris, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
  -- viseur virtuel
  local vx, vy = cx + dx, cy + dy
  disque(vx, vy, 6, Color(255, 255, 255, 230))
  disque(vx, vy, 3, Color(40, 120, 255, 255))
end

---------------------------------------------------------------------------
-- Abonnement à la fiche du patient visé, aide de visée, cartes de résultats
---------------------------------------------------------------------------
function MEDIC.Abonner(p)
  if MEDIC.Abonne == p then return end
  MEDIC.Abonne = p
  MEDIC.Ouvrir(p)
end

local cartes, vuCle = {}, nil
local function suivreConstats()
  local f = MEDIC.Fiche
  local c = f and f.constats and f.constats[1]
  if not c then return end
  local cle = c.h .. c.titre .. (c.par or "")
  if vuCle == nil then vuCle = cle return end
  if cle == vuCle then return end
  vuCle = cle
  table.insert(cartes, 1, { t = RealTime(), titre = c.titre, h = c.h, l = c.l, nom = f.nom })
  while #cartes > 3 do table.remove(cartes) end
end

local function dessinerCartes()
  local w = 420
  local x = ScrW() - w - 20
  local y = ScrH() * 0.3
  local now = RealTime()
  for i = #cartes, 1, -1 do if now - cartes[i].t > 30 then table.remove(cartes, i) end end
  for _, c in ipairs(cartes) do
    local a = math.Clamp((30 - (now - c.t)) * 2, 0, 1)
    local lignes = {}
    for _, l in ipairs(c.l) do for _, s in ipairs(envelopper(l, "MedicNormal", w - 24)) do lignes[#lignes + 1] = s end end
    local h = 36 + #lignes * 20
    draw.RoundedBox(8, x, y, w, h, Color(14, 16, 20, 225 * a))
    draw.RoundedBox(0, x, y + 6, 4, h - 12, Color(70, 140, 255, 255 * a))
    draw.SimpleText(c.titre .. "  ·  " .. (c.nom or ""), "MedicNormal", x + 14, y + 8, Color(120, 175, 255, 255 * a))
    for j, l in ipairs(lignes) do draw.SimpleText(l, "MedicNormal", x + 14, y + 12 + j * 20, Color(240, 240, 240, 255 * a)) end
    y = y + h + 8
  end
end

local function avecArmeMedicale()
  local w = LocalPlayer():GetActiveWeapon()
  return IsValid(w) and C.CapacitesArmes[w:GetClass()] ~= nil
end

local function dessinerVisee()
  local p, e, zone, cote, pos = MEDIC.Vise()
  local w, h = ScrW(), ScrH()
  if not IsValid(p) then
    draw.SimpleTextOutlined(L("aide_soi"), "MedicPetit", w / 2, h - 120, Color(220, 220, 220, 160), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 160))
    return
  end
  MEDIC.Abonner(p)
  if not MEDIC.ZoneACote(zone or "") then cote = nil end
  -- repère sur la zone visée
  if pos then
    local s = pos:ToScreen()
    if s.visible then
      local r = 10 + math.sin(RealTime() * 6) * 2
      surface.DrawCircle(s.x, s.y, r, 90, 170, 255, 230)
      surface.DrawCircle(s.x, s.y, r + 1, 90, 170, 255, 120)
    end
  end
  -- panneau d'information
  local f = fiche(p)
  local lignes = {}
  for _, s in ipairs(f.saign or {}) do
    if s.z == zone and (s.c == nil or cote == nil or s.c == cote) then
      lignes[#lignes + 1] = { L("vise_saign_" .. math.Clamp(s.n, 1, 3)), COUL.sang }
    end
  end
  for _, d in ipairs(f.disp or {}) do
    if d.z == zone and (d.c == nil or cote == nil or d.c == cote) then lignes[#lignes + 1] = { MEDIC.NomTraitement(d.tx) .. " (" .. (d.h or "") .. ")", COUL.jaune } end
  end
  local titre = MEDIC.Nom(p) .. "  ·  " .. (zone and MEDIC.NomZone(zone, cote) or "")
  local bw = 460
  local bh = 58 + #lignes * 18
  local x, y = w / 2 - bw / 2, h - 150 - #lignes * 18
  draw.RoundedBox(8, x, y, bw, bh, Color(14, 16, 20, 200))
  draw.SimpleText(titre, "MedicNormal", w / 2, y + 8, COUL.texte, TEXT_ALIGN_CENTER)
  for i, l in ipairs(lignes) do draw.SimpleText(l[1], "MedicPetit", w / 2, y + 12 + i * 18, l[2], TEXT_ALIGN_CENTER) end
  draw.SimpleText(L("aide_vise"), "MedicPetit", w / 2, y + bh - 22, COUL.gris, TEXT_ALIGN_CENTER)
end

hook.Add("HUDPaint", "MEDIC_Roue", function()
  local ply = LocalPlayer()
  if not IsValid(ply) then return end
  suivreConstats()
  dessinerCartes()
  if R then
    if not IsValid(R.patient) or not MEDIC.EnVie(R.patient) then R = nil return end
    dessinerRoue()
    return
  end
  if IsValid(MEDIC.Menu) or not avecArmeMedicale() or MEDIC.Capture() then return end
  dessinerVisee()
end)

-- Se désabonner du patient quand on s'éloigne
timer.Create("MEDIC_Abonnement", 1, 0, function()
  local p = MEDIC.Abonne
  if not IsValid(p) then MEDIC.Abonne = nil return end
  local e = corps(p)
  if not IsValid(e) or LocalPlayer():GetPos():Distance(e:GetPos()) > C.DistanceSoin + 200 then
    MEDIC.Abonne = nil
    if MEDIC.Epingle ~= p and not IsValid(MEDIC.Menu) then MEDIC.Ouvrir(NULL) end
  end
end)
