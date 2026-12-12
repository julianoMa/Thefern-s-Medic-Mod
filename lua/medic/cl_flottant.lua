--[[---------------------------------------------------------------------------
  Menu flottant sur le patient.
  - Les zones du corps sont des points cliquables posés sur le modèle 3D
    (os du squelette). Cliquer une zone affiche ses gestes.
  - Un petit menu à côté du patient donne le bilan, les gestes globaux, les
    médicaments, le moniteur et l'échographie.
  - Clic droit : retour (ou fermer). Échap : fermer. S'éloigner : fermer.
  - Fermer le menu annule l'action en cours.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local COUL = {
  fond = Color(18, 20, 24, 230), ligne = Color(44, 48, 56, 235), survol = Color(64, 72, 88, 245),
  texte = Color(240, 240, 240), gris = Color(150, 155, 165), jaune = Color(255, 205, 70),
  vert = Color(40, 110, 70, 245), vertClair = Color(80, 210, 120), bleu = Color(45, 105, 200, 245),
  rouge = Color(150, 45, 45, 245), off = Color(30, 32, 36, 220),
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

---------------------------------------------------------------------------
-- Ouverture / fermeture
---------------------------------------------------------------------------
function MEDIC.FlotActif() return MEDIC.Flot ~= nil and not IsValid(MEDIC.Menu) end

local function fermer(sansStop)
  local F = MEDIC.Flot
  if not F then return end
  MEDIC.Flot = nil
  local ply = LocalPlayer()
  if not sansStop and (occupe() or ply:GetNWString("MedicContinu", "") ~= "") and IsValid(F.patient) then
    MEDIC.Action(MEDIC.ACT.STOP, F.patient)
  end
  if IsValid(F.ecran) then F.ecran:Remove() end
  gui.EnableScreenClicker(false)
  if MEDIC.Epingle ~= F.patient and not IsValid(MEDIC.Menu) then MEDIC.Ouvrir(NULL) end
end
MEDIC.FermerFlottant = fermer

function MEDIC.OuvrirFlottant(ent)
  local patient = MEDIC.PatientDe(ent)
  if not IsValid(patient) then return end
  if MEDIC.Flot and MEDIC.Flot.patient == patient then return end
  if MEDIC.Flot then fermer(true) end
  if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
  MEDIC.Ouvrir(patient)
  MEDIC.Flot = { patient = patient, page = "racine", t0 = RealTime(), vu = nil }
  gui.EnableScreenClicker(true)
end
-- La prise en charge (clic gauche avec le sac, medic_fiche, banc de test) ouvre le menu flottant
MEDIC.OuvrirMenu = MEDIC.OuvrirFlottant

---------------------------------------------------------------------------
-- Points des zones sur le corps
---------------------------------------------------------------------------
local OS = {
  { z = "tete", b = { "ValveBiped.Bip01_Head1" } },
  { z = "cou", b = { "ValveBiped.Bip01_Neck1" } },
  { z = "thorax", c = "D", b = { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_R_UpperArm" }, f = 0.45 },
  { z = "thorax", c = "G", b = { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_L_UpperArm" }, f = 0.45 },
  { z = "abdomen", b = { "ValveBiped.Bip01_Spine", "ValveBiped.Bip01_Spine1" }, f = 0.5 },
  { z = "bassin", b = { "ValveBiped.Bip01_Pelvis" } },
  { z = "bras", c = "D", b = { "ValveBiped.Bip01_R_Forearm" } },
  { z = "bras", c = "G", b = { "ValveBiped.Bip01_L_Forearm" } },
  { z = "jambe", c = "D", b = { "ValveBiped.Bip01_R_Calf" } },
  { z = "jambe", c = "G", b = { "ValveBiped.Bip01_L_Calf" } },
}
-- Silhouette 2D de secours (soi-même, modèle sans squelette humain), vue de face
local OS2D = {
  tete = { 0, -150 }, cou = { 0, -118 }, thoraxD = { -24, -80 }, thoraxG = { 24, -80 }, abdomen = { 0, -30 },
  bassin = { 0, 12 }, brasD = { -66, -40 }, brasG = { 66, -40 }, jambeD = { -22, 100 }, jambeG = { 22, 100 },
}
local LIENS = {
  { "tete", "cou" }, { "cou", "thoraxD" }, { "cou", "thoraxG" }, { "thoraxD", "abdomen" }, { "thoraxG", "abdomen" },
  { "abdomen", "bassin" }, { "thoraxD", "brasD" }, { "thoraxG", "brasG" }, { "bassin", "jambeD" }, { "bassin", "jambeG" },
}

local function posOs(ent, nom)
  local id = ent:LookupBone(nom)
  if not id then return end
  local m = ent:GetBoneMatrix(id)
  if m then return m:GetTranslation() end
end

local function pointsZones(patient)
  local pts = {}
  local ent = corps(patient)
  if IsValid(ent) and not (patient == LocalPlayer() and ent == patient) then
    for _, o in ipairs(OS) do
      local a = posOs(ent, o.b[1])
      if a and o.b[2] then
        local b = posOs(ent, o.b[2])
        if b then a = LerpVector(o.f or 0.5, a, b) end
      end
      if a then
        local s = a:ToScreen()
        if s.visible then pts[#pts + 1] = { z = o.z, c = o.c, x = s.x, y = s.y, cle = o.z .. (o.c or "") } end
      end
    end
    if #pts >= 6 then
      local d = EyePos():Distance(ent:WorldSpaceCenter())
      return pts, math.Clamp(1500 / math.max(d, 1), 9, 20), false
    end
  end
  -- secours : silhouette 2D à gauche de l'écran
  pts = {}
  local cx, cy = ScrW() * 0.33, ScrH() * 0.5
  for _, o in ipairs(OS) do
    local k = o.z .. (o.c or "")
    local p = OS2D[k]
    pts[#pts + 1] = { z = o.z, c = o.c, x = cx + p[1] * 1.3, y = cy + p[2] * 1.3, cle = k }
  end
  return pts, 16, true
end

---------------------------------------------------------------------------
-- Pages du menu
---------------------------------------------------------------------------
local MONITO = { scope = true, electrodes_defib = true, capno = true, sonde_temp = true, bloc = true }

local function gesteDispoSur(G, zone)
  if zone == nil then return G.zone == nil and not G.zonefixe end
  if G.zonefixe then return G.zonefixe == zone end
  if G.zone == "choix" then return true end
  return type(G.zone) == "table" and table.HasValue(G.zone, zone)
end
local function enPlace(tx, zone, cote)
  for _, d in ipairs(MEDIC.Fiche and MEDIC.Fiche.disp or {}) do
    if d.tx == tx and (zone == nil or d.z == zone) and (cote == nil or d.c == nil or d.c == cote) then return d end
  end
end
local function enCours(tx)
  for _, c in ipairs(MEDIC.Fiche and MEDIC.Fiche.cont or {}) do if c.tx == tx then return c end end
end
local function abordPose()
  for _, d in ipairs(MEDIC.Fiche and MEDIC.Fiche.disp or {}) do if d.tx == "vvp" or d.tx == "vio" then return d.tx end end
end

local function envoyerGeste(patient, id, zone, cote)
  MEDIC.Action(MEDIC.ACT.GESTE, patient, function()
    net.WriteUInt(MEDIC.GesteIdx[id], 8)
    net.WriteUInt(MEDIC.ZoneIdx[zone or ""] or 0, 3)
    net.WriteUInt(cote == "G" and 1 or cote == "D" and 2 or 0, 2)
  end)
end
local function retirer(patient, cle)
  MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString(cle) end)
end
local function examen(patient, id)
  MEDIC.Action(MEDIC.ACT.EXAMEN, patient, function() net.WriteString(id) end)
end

-- Boutons de gestes pour une zone (ou le corps entier)
local function itemsGestes(items, patient, zone, cote)
  local ids = {}
  for id, G in pairs(MEDIC.Gestes) do
    if not MONITO[id] and gesteDispoSur(G, zone) and peut(id) then ids[#ids + 1] = id end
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
    local d = G.dispo and enPlace(id, z, c)
    local en = G.continu and enCours(id)
    if d then
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = L("retirer"), style = "vert", fn = function() retirer(patient, d.k) end }
    elseif en then
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = L("arreter"), style = "vert", fn = function() envoyerGeste(patient, id, z, c) end }
    else
      items[#items + 1] = { t = MEDIC.NomTraitement(id), fn = function() envoyerGeste(patient, id, z, c) end }
    end
  end
end

local PAGES = {}
local PARENT = { zone = "racine", bilan = "racine", global = "racine", medocs = "racine", moniteur = "racine", echo = "racine", medoc = "medocs" }

PAGES.racine = function(F, items)
  local p = F.patient
  F.sous = L("flot_aide")
  items[#items + 1] = { t = L("flot_bilan"), d = "›", fn = function() F.page = "bilan" end }
  items[#items + 1] = { t = L("flot_global"), d = "›", fn = function() F.page = "global" end }
  items[#items + 1] = { t = L("flot_medocs"), d = "›", fn = function() F.page = "medocs" end }
  items[#items + 1] = { t = L("flot_moniteur"), d = "›", fn = function() F.page = "moniteur" end }
  if peut("echo") then items[#items + 1] = { t = L("flot_echo"), d = "›", fn = function() F.page = "echo" end } end
  items[#items + 1] = { t = L("flot_dossier"), style = "bleu", fn = function() MEDIC.OuvrirDossier(p) end }
  if p ~= LocalPlayer() then
    items[#items + 1] = { t = L("transporter"), fn = function() MEDIC.Action(MEDIC.ACT.TRANSPORT, p) end }
  end
  items[#items + 1] = { t = L("fermer"), style = "rouge", fn = function() fermer() end }
end

PAGES.zone = function(F, items)
  local p = F.patient
  F.titre = MEDIC.NomZone(F.zone, F.cote)
  items[#items + 1] = { t = L("examiner_zone", MEDIC.NomZone(F.zone, F.cote)), style = "bleu", fn = function() examen(p, "zone_" .. F.zone) end }
  itemsGestes(items, p, F.zone, F.cote)
  F.resultat = true
end

PAGES.bilan = function(F, items)
  local p = F.patient
  F.titre = L("flot_bilan")
  local ordre = { { "conscience", "A" }, { "va", "A" }, { "ventilation", "B" }, { "circulation", "C" }, { "neuro", "D" },
    { "douleur" }, { "temperature", "E" }, { "glycemie" }, { "brulures", "E" } }
  for _, o in ipairs(ordre) do
    items[#items + 1] = { t = (o[2] and (o[2] .. "   ") or "     ") .. L("ex_" .. o[1]), fn = function() examen(p, o[1]) end }
  end
  F.resultat = true
end

PAGES.global = function(F, items)
  local p = F.patient
  F.titre = L("gestes_global")
  itemsGestes(items, p, nil, nil)
  local f = MEDIC.Fiche or {}
  for _, s in ipairs(f.pse or {}) do
    items[#items + 1] = { t = "PSE " .. MEDIC.NomTraitement(s.id) .. " " .. s.dose .. " mg/h", d = L("arreter"), style = "vert",
      fn = function() retirer(p, "pse:" .. s.id) end }
  end
  for _, s in ipairs(f.perfs or {}) do
    items[#items + 1] = { t = MEDIC.NomTraitement(s.id), d = L("perf_reste", s.reste), style = "vert", off = true }
  end
end

PAGES.medocs = function(F, items)
  F.titre = L("flot_medocs")
  local a = abordPose()
  F.sous = a and L("abord_ok", MEDIC.NomTraitement(a)) or L("abord_aucun")
  F.sousCouleur = a and COUL.vertClair or COUL.jaune
  local ids = {}
  for _, id in ipairs(MEDIC.MedicamentIds) do if peut(id) then ids[#ids + 1] = id end end
  table.sort(ids, function(x, y) return MEDIC.NomTraitement(x) < MEDIC.NomTraitement(y) end)
  for _, id in ipairs(ids) do
    items[#items + 1] = { t = MEDIC.NomTraitement(id), d = "›", fn = function() F.medoc = id F.page = "medoc" end }
  end
end

PAGES.medoc = function(F, items)
  local p, id = F.patient, F.medoc
  local M = MEDIC.Pharmaco[id]
  if not M then F.page = "medocs" return end
  F.titre = MEDIC.NomTraitement(id)
  F.sous = M.indic
  local a = abordPose()
  for i, pr in ipairs(M.presentations) do
    for _, v in ipairs(pr.voies) do
      local besoin = MEDIC.VoiesVasculaires[v] and not a
      items[#items + 1] = { t = pr.label:gsub("%s*%(.-%)", ""), d = v, off = besoin, fn = function()
        MEDIC.Action(MEDIC.ACT.MEDOC, p, function()
          net.WriteUInt(MEDIC.MedicamentIdx[id], 6) net.WriteUInt(i, 4) net.WriteUInt(MEDIC.VoieIdx[v], 4)
        end)
      end }
    end
  end
  if not a then items[#items + 1] = { t = L("abord_aucun"), style = "note" } end
end

PAGES.moniteur = function(F, items)
  local p = F.patient
  F.titre = L("flot_moniteur")
  for _, id in ipairs({ "scope", "electrodes_defib", "capno", "sonde_temp" }) do
    if peut(id) then
      local d = enPlace(id)
      items[#items + 1] = { t = MEDIC.NomTraitement(id), d = d and L("retirer") or nil, style = d and "vert" or nil, fn = function()
        if d then retirer(p, d.k) else envoyerGeste(p, id) end
      end }
    end
  end
  items[#items + 1] = { t = L("flot_ecran"), style = IsValid(F.ecran) and "vert" or "bleu", fn = function()
    if IsValid(F.ecran) then F.ecran:Remove() return end
    local e = vgui.Create("DPanel")
    e:SetSize(math.min(620, ScrW() * 0.45), 440)
    e:SetPos(12, ScrH() - 452)
    e.Paint = function(_, w, h) draw.RoundedBox(8, 0, 0, w, h, COUL.fond) end
    local df = MEDIC.CreerDefib(e, p) df:Dock(BOTTOM) df:SetTall(160) df:DockMargin(6, 4, 6, 6)
    local sc = MEDIC.CreerScope(e, p) sc:Dock(FILL) sc:DockMargin(6, 6, 6, 0)
    F.ecran = e
  end }
  items[#items + 1] = { t = L("pni_mesurer"), fn = function() MEDIC.Action(MEDIC.ACT.PNI, p) end }
  items[#items + 1] = { t = L("pni_auto"), style = (MEDIC.Fiche and MEDIC.Fiche.pni_auto) and "vert" or nil, fn = function() MEDIC.Action(MEDIC.ACT.PNI_AUTO, p) end }
  items[#items + 1] = { t = L("epingler"), style = (MEDIC.Epingle == p) and "vert" or nil, fn = function()
    MEDIC.Epingle = (MEDIC.Epingle == p) and nil or p
  end }
end

PAGES.echo = function(F, items)
  local p = F.patient
  F.titre = L("flot_echo")
  items[#items + 1] = { t = "eFAST", style = "bleu", fn = function() MEDIC.Imaging.Request(p, "echo", { "thorax", "abdomen", "bassin" }) end }
  for _, z in ipairs(MEDIC.Zones) do
    items[#items + 1] = { t = L("echo_de", MEDIC.NomZone(z)), fn = function() MEDIC.Imaging.Request(p, "echo", { z }) end }
  end
end

---------------------------------------------------------------------------
-- Dessin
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
  if table.Count(cacheTexte) > 400 then cacheTexte = {} end
  return lignes
end

local rects, points = {}, {}
local ancreX, ancreY
function MEDIC.AncreFlottant() return ancreX, ancreY end

local function dans(r, x, y) return x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end

local function dessinerPoints(F, pts, r, en2D, mx, my)
  local f = MEDIC.Fiche or {}
  local t = RealTime()
  local idx = {}
  for _, p in ipairs(pts) do idx[p.cle] = p end
  if en2D then
    for _, l in ipairs(LIENS) do
      local a, b = idx[l[1]], idx[l[2]]
      if a and b then surface.SetDrawColor(120, 125, 135, 140) surface.DrawLine(a.x, a.y, b.x, b.y) end
    end
  end
  for _, p in ipairs(pts) do
    local sel = F.page == "zone" and F.zone == p.z and (p.c == nil or F.cote == p.c)
    local survol = (mx - p.x) ^ 2 + (my - p.y) ^ 2 <= (r + 4) ^ 2
    p.survol = survol
    -- saignement visible
    for _, s in ipairs(f.saign or {}) do
      if s.z == p.z and (s.c == nil or p.c == nil or s.c == p.c) then
        local rr = r + 4 + s.n * 3 + math.sin(t * (3 + s.n * 2)) * 3
        surface.DrawCircle(p.x, p.y, rr, 230, 30, 30, 230)
        surface.DrawCircle(p.x, p.y, rr - 1, 230, 30, 30, 160)
      end
    end
    local col = sel and Color(60, 140, 255, 235) or (survol and Color(255, 255, 255, 220) or Color(255, 255, 255, 70))
    draw.RoundedBox(r, p.x - r, p.y - r, r * 2, r * 2, col)
    surface.DrawCircle(p.x, p.y, r, 255, 255, 255, 200)
    -- dispositifs posés sur la zone
    local n = 0
    for _, d in ipairs(f.disp or {}) do
      if d.z == p.z and (d.c == nil or p.c == nil or d.c == p.c) then
        n = n + 1
        draw.RoundedBox(3, p.x + r - 2 + (n - 1) * 7, p.y - r - 2, 6, 6, COUL.jaune)
      end
    end
    if survol then
      draw.SimpleTextOutlined(MEDIC.NomZone(p.z, p.c), "MedicNormal", p.x, p.y - r - 8, COUL.texte, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, 200))
    end
  end
end

local LARG, HL = 300, 30

local function dessinerMenu(F, pts, mx, my)
  F.titre, F.sous, F.sousCouleur, F.resultat = nil, nil, nil, nil
  local items = {}
  local page = PAGES[F.page] or PAGES.racine
  page(F, items)
  local p = F.patient
  local f = MEDIC.Fiche or {}

  -- position : à droite du patient (ou à gauche si pas de place)
  local minX, maxX, sy = ScrW(), 0, 0
  for _, q in ipairs(pts) do minX = math.min(minX, q.x) maxX = math.max(maxX, q.x) sy = sy + q.y end
  local cy = #pts > 0 and sy / #pts or ScrH() / 2
  local parCol = math.max(6, math.floor((ScrH() - 240) / (HL + 4)))
  local nCol = math.max(1, math.ceil(#items / parCol))
  local w = LARG * nCol + (nCol - 1) * 6 + 20
  local lignes = math.min(#items, parCol)
  local sous = F.sous and envelopper(F.sous, "MedicPetit", w - 24) or {}
  local hEntete = 54 + #sous * 16
  local h = hEntete + lignes * (HL + 4) + 30
  local x = maxX + 60
  if x + w > ScrW() - 10 then x = minX - 60 - w end
  x = math.Clamp(x, 10, ScrW() - w - 10)
  local y = math.Clamp(cy - h / 2, 10, ScrH() - h - 10)

  draw.RoundedBox(8, x, y, w, h, COUL.fond)
  -- en-tête : nom, état, constantes
  draw.SimpleText(F.titre or MEDIC.Nom(p), "MedicMoyen", x + 12, y + 8, COUL.texte)
  local etat = {}
  if F.titre then etat[#etat + 1] = MEDIC.Nom(p) end
  if f.sol then etat[#etat + 1] = L("etat_sol") end
  if f.transport then etat[#etat + 1] = L("transport_par", f.transport) end
  local S = MEDIC.Scope[p]
  if S and S.scope and CurTime() - (S.recu or 0) < 3 then
    local arret = S.rythme == "FV" or S.rythme == "ASYSTOLIE" or S.rythme == "TVSP" or S.rythme == "AESP"
    etat[#etat + 1] = (arret and S.rythme or ("FC " .. S.fc)) .. "  SpO2 " .. (S.spo2 or "?")
    if f.pni and f.pni.tas then etat[#etat + 1] = "PNI " .. f.pni.tas .. "/" .. f.pni.tad end
  end
  draw.SimpleText(table.concat(etat, "  ·  "), "MedicPetit", x + 12, y + 34, COUL.gris)
  for i, l in ipairs(sous) do
    draw.SimpleText(l, "MedicPetit", x + 12, y + 36 + i * 16, F.sousCouleur or COUL.gris)
  end

  local busy = occupe()
  for i, it in ipairs(items) do
    local col = math.floor((i - 1) / parCol)
    local row = (i - 1) % parCol
    local r = { x = x + 10 + col * (LARG + 6), y = y + hEntete + row * (HL + 4), w = LARG, h = HL }
    if it.style == "note" then
      draw.SimpleText(it.t, "MedicPetit", r.x + 4, r.y + HL / 2, COUL.jaune, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
      local off = it.off or busy
      local survol = not off and dans(r, mx, my)
      local c = (it.style == "vert" and COUL.vert) or (it.style == "bleu" and COUL.bleu) or (it.style == "rouge" and COUL.rouge) or COUL.ligne
      if off then c = COUL.off elseif survol then c = Color(math.min(c.r + 30, 255), math.min(c.g + 30, 255), math.min(c.b + 30, 255), 250) end
      draw.RoundedBox(5, r.x, r.y, r.w, r.h, c)
      draw.SimpleText(it.t, "MedicNormal", r.x + 10, r.y + HL / 2, off and COUL.gris or COUL.texte, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
      if it.d then draw.SimpleText(it.d, "MedicPetit", r.x + r.w - 10, r.y + HL / 2, COUL.gris, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
      if not off and it.fn then r.fn = it.fn rects[#rects + 1] = r end
    end
  end
  local aide = (F.page == "racine") and L("flot_fermer_aide") or L("flot_retour")
  draw.SimpleText(aide, "MedicPetit", x + 12, y + h - 22, COUL.gris)
  rects[#rects + 1] = { x = x, y = y, w = w, h = h } -- le fond du menu absorbe les clics

  -- dernier résultat d'examen
  local cst = f.constats and f.constats[1]
  if cst then
    local cle = cst.h .. cst.titre
    if F.vu == nil then F.vu = cle end
    if F.vu ~= cle then F.vu = cle F.resT = RealTime() end
    if F.resultat or (F.resT and RealTime() - F.resT < 15) then
      local lignesR = {}
      for _, l in ipairs(cst.l) do for _, s in ipairs(envelopper(l, "MedicNormal", w - 24)) do lignesR[#lignesR + 1] = s end end
      local hr = 40 + #lignesR * 20
      local yr = y + h + 8
      if yr + hr > ScrH() - 10 then yr = math.max(10, y - hr - 8) end
      draw.RoundedBox(8, x, yr, w, hr, COUL.fond)
      draw.SimpleText(cst.titre .. "   " .. cst.h, "MedicNormal", x + 12, yr + 8, Color(110, 170, 255))
      for i, l in ipairs(lignesR) do draw.SimpleText(l, "MedicNormal", x + 12, yr + 12 + i * 20, COUL.texte) end
    end
  end
end

hook.Add("HUDPaint", "MEDIC_Flottant", function()
  rects = {}
  local F = MEDIC.Flot
  if not F or IsValid(MEDIC.Menu) then ancreX, ancreY = nil, nil return end
  local mx, my = gui.MousePos()
  local pts, r, en2D = pointsZones(F.patient)
  points = { pts = pts, r = r }
  local sx, sy, n = 0, 0, 0
  for _, p in ipairs(pts) do
    if p.z == "thorax" or p.z == "abdomen" then sx, sy, n = sx + p.x, sy + p.y, n + 1 end
  end
  if n > 0 then ancreX, ancreY = sx / n, sy / n else ancreX, ancreY = ScrW() / 2, ScrH() / 2 end
  dessinerPoints(F, pts, r, en2D, mx, my)
  dessinerMenu(F, pts, mx, my)
  if MEDIC.DessinerQTE then MEDIC.DessinerQTE() end
end)

---------------------------------------------------------------------------
-- Entrées
---------------------------------------------------------------------------
local function clicGauche(F, appui)
  local x, y = gui.MousePos()
  if MEDIC.QTEClic and MEDIC.QTEClic(x, y, appui) then return end
  if appui and not occupe() then
    for i = 1, #rects do
      local r = rects[i]
      if dans(r, x, y) then
        if r.fn then
          r.fn()
          surface.PlaySound("ui/buttonclick.wav")
        end
        return
      end
    end
    for _, p in ipairs(points.pts or {}) do
      if (x - p.x) ^ 2 + (y - p.y) ^ 2 <= ((points.r or 12) + 4) ^ 2 then
        F.page, F.zone, F.cote = "zone", p.z, p.c
        if not MEDIC.ZoneACote(p.z) then F.cote = nil end
        surface.PlaySound("ui/buttonrollover.wav")
        return
      end
    end
  end
  if MEDIC.RythmeClic then MEDIC.RythmeClic(appui) end
end

local function clicDroit(F)
  if F.page == "racine" then fermer() return end
  F.page = PARENT[F.page] or "racine"
end

hook.Add("Think", "MEDIC_Flottant", function()
  local F = MEDIC.Flot
  if not F then return end
  local ply = LocalPlayer()
  local ent = corps(F.patient)
  if not MEDIC.EnVie(F.patient) or not IsValid(ent) or not ply:Alive()
    or ply:GetPos():Distance(ent:WorldSpaceCenter()) > C.DistanceSoin + 90 then
    fermer()
    return
  end
  if IsValid(MEDIC.Menu) then F.dossier = true return end
  if F.dossier then F.dossier = false gui.EnableScreenClicker(true) end
  if gui.IsGameUIVisible() then fermer() return end
  -- souris au-dessus d'un panneau (écran du scope, défibrillateur) : ces clics lui reviennent
  local hp = vgui.GetHoveredPanel()
  local surPanneau = IsValid(hp) and hp ~= vgui.GetWorldPanel()
  local x, y = gui.MousePos()
  local surMenu = false
  for i = 1, #rects do if dans(rects[i], x, y) then surMenu = true break end end
  MEDIC.SourisSurMenu = surMenu or surPanneau
  local g = input.IsMouseDown(MOUSE_LEFT)
  local d = input.IsMouseDown(MOUSE_RIGHT)
  if g ~= (F.g or false) then
    F.g = g
    if not surPanneau or not g then clicGauche(F, g) end
  end
  if d and not F.d and not surPanneau then clicDroit(F) end
  F.d = d
end)

-- Pas de tir ni de clic d'arme tant que le menu est ouvert
hook.Add("CreateMove", "MEDIC_Flottant", function(cmd)
  if MEDIC.Flot then
    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)
  end
end)

-- Une action à QTE lancée ailleurs (dossier complet, appareil d'hôpital) : on revient au patient
hook.Add("Think", "MEDIC_FlottantAuto", function()
  local ply = LocalPlayer()
  if not IsValid(ply) or not C.QTE then return end
  local qte = ply:GetNWString("MedicActTypes", "") ~= "" and ply:GetNWFloat("MedicActFin", 0) > CurTime()
  local rythme = C.QTERythme and MEDIC.QTEContinus[ply:GetNWString("MedicContinu", "")] ~= nil
  if not (qte or rythme) then return end
  if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
  if not MEDIC.Flot then
    local p = ply:GetNWEntity("MedicActPatient")
    if IsValid(p) then MEDIC.OuvrirFlottant(p) end
  end
end)
