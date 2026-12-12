--[[---------------------------------------------------------------------------
  Fiche d'intervention (interface du soignant)
  Gauche : silhouette cliquable (zones, côtés, hémorragies visibles, dispositifs)
  Onglets : Bilan, Gestes, Pharmacie, Scope / défibrillateur, Imagerie, Journal
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local COUL = {
  fond = Color(22, 24, 28, 250), panneau = Color(32, 35, 40), bord = Color(60, 64, 72), texte = Color(230, 230, 230),
  gris = Color(150, 150, 150), rouge = Color(220, 50, 50), vert = Color(80, 200, 120), bleu = Color(80, 160, 255),
  jaune = Color(255, 200, 60), selection = Color(80, 160, 255, 90),
}

function MEDIC.CapacitesLocales()
  if not C.ExigerArme then return { ["*"] = true } end
  local w = LocalPlayer():GetActiveWeapon()
  return IsValid(w) and C.CapacitesArmes[w:GetClass()] or {}
end
local function peut(cap)
  local c = MEDIC.CapacitesLocales()
  return c["*"] or c[cap]
end

local function bouton(parent, txt, fn, w, h)
  local b = vgui.Create("DButton", parent)
  b:SetText(txt)
  b:SetFont("MedicNormal")
  b:SetSize(w or 180, h or 30)
  b:SetTextColor(COUL.texte)
  b.Paint = function(self, ww, hh)
    local c = self:IsEnabled() and (self:IsHovered() and Color(60, 66, 78) or Color(44, 48, 56)) or Color(34, 34, 34)
    draw.RoundedBox(4, 0, 0, ww, hh, c)
    if self.Actif then surface.SetDrawColor(COUL.jaune) surface.DrawOutlinedRect(0, 0, ww, hh, 2) end
  end
  b.DoClick = fn
  return b
end

---------------------------------------------------------------------------
-- Silhouette
---------------------------------------------------------------------------
local ZONES_UI = {
  { z = "tete", forme = "cercle", x = 100, y = 38, r = 26 },
  { z = "cou", x = 88, y = 64, w = 24, h = 18 },
  { z = "thorax", c = "D", x = 64, y = 82, w = 36, h = 72 },
  { z = "thorax", c = "G", x = 100, y = 82, w = 36, h = 72 },
  { z = "abdomen", x = 66, y = 154, w = 68, h = 50 },
  { z = "bassin", x = 64, y = 204, w = 72, h = 30 },
  { z = "bras", c = "D", x = 34, y = 86, w = 28, h = 136 },
  { z = "bras", c = "G", x = 138, y = 86, w = 28, h = 136 },
  { z = "jambe", c = "D", x = 66, y = 234, w = 32, h = 156 },
  { z = "jambe", c = "G", x = 102, y = 234, w = 32, h = 156 },
}

local function dansZone(Z, x, y)
  if Z.forme == "cercle" then return (x - Z.x) ^ 2 + (y - Z.y) ^ 2 <= Z.r ^ 2 end
  return x >= Z.x and x <= Z.x + Z.w and y >= Z.y and y <= Z.y + Z.h
end

local function centre(Z)
  if Z.forme == "cercle" then return Z.x, Z.y end
  return Z.x + Z.w / 2, Z.y + Z.h / 2
end

local function creerSilhouette(parent, etat)
  local p = vgui.Create("DPanel", parent)
  p:SetSize(200, 400)
  p.Paint = function(self, w, h)
    local f = MEDIC.Fiche or {}
    local mx, my = self:CursorPos()
    for _, Z in ipairs(ZONES_UI) do
      local sel = etat.zone == Z.z and (Z.c == nil or etat.cote == Z.c)
      local hover = dansZone(Z, mx, my)
      local col = sel and Color(80, 160, 255, 200) or (hover and Color(120, 120, 140) or Color(85, 88, 96))
      if Z.forme == "cercle" then
        draw.RoundedBox(Z.r, Z.x - Z.r, Z.y - Z.r, Z.r * 2, Z.r * 2, col)
      else
        draw.RoundedBox(6, Z.x, Z.y, Z.w, Z.h, col)
        surface.SetDrawColor(20, 20, 20) surface.DrawOutlinedRect(Z.x, Z.y, Z.w, Z.h)
      end
    end
    -- hémorragies visibles
    local t = CurTime()
    for _, s in ipairs(f.saign or {}) do
      for _, Z in ipairs(ZONES_UI) do
        if Z.z == s.z and (Z.c == nil or s.c == nil or Z.c == s.c) then
          local cx, cy = centre(Z)
          local r = 4 + s.n * 3 + math.sin(t * (2 + s.n * 2)) * 2
          draw.RoundedBox(r, cx - r, cy - r, r * 2, r * 2, Color(200, 0, 0, 230))
          break
        end
      end
    end
    -- dispositifs
    local lignes = {}
    for _, d in ipairs(f.disp or {}) do
      local cx, cy = 100, 300
      if d.z then
        for _, Z in ipairs(ZONES_UI) do if Z.z == d.z and (Z.c == nil or d.c == nil or Z.c == d.c) then cx, cy = centre(Z) break end end
        lignes[cx .. ":" .. cy] = (lignes[cx .. ":" .. cy] or 0) + 1
        local n = lignes[cx .. ":" .. cy]
        draw.SimpleText("■", "MedicPetit", cx - 4 + n * 7, cy + 10, COUL.jaune)
      end
    end
    draw.SimpleText(L("silh_droite"), "MedicPetit", 8, 4, COUL.gris)
    draw.SimpleText(L("silh_gauche"), "MedicPetit", w - 8, 4, COUL.gris, TEXT_ALIGN_RIGHT)
  end
  p.OnMousePressed = function(self)
    local mx, my = self:CursorPos()
    for _, Z in ipairs(ZONES_UI) do
      if dansZone(Z, mx, my) then
        etat.zone = Z.z
        etat.cote = Z.c
        if Z.z == "thorax" and not MEDIC.ZoneACote("thorax") then etat.cote = nil end
        return
      end
    end
  end
  return p
end

---------------------------------------------------------------------------
-- Onglets
---------------------------------------------------------------------------
local function liste(parent)
  local r = vgui.Create("RichText", parent)
  r:Dock(FILL)
  r.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(14, 15, 18)) end
  r.PerformLayout = function(self) self:SetFontInternal("MedicNormal") end
  return r
end

local function ongletBilan(parent, patient, etat)
  local p = vgui.Create("DPanel", parent) p.Paint = nil
  local haut = vgui.Create("DIconLayout", p)
  haut:Dock(TOP) haut:SetTall(112) haut:SetSpaceX(6) haut:SetSpaceY(6) haut:DockMargin(0, 0, 0, 6)
  local function ex(id)
    MEDIC.Action(MEDIC.ACT.EXAMEN, patient, function() net.WriteString(id) end)
  end
  for _, id in ipairs({ "conscience", "va", "ventilation", "circulation", "neuro", "douleur", "temperature", "glycemie", "brulures" }) do
    local b = haut:Add(bouton(nil, L("ex_" .. id), function() ex(id) end, 150, 30))
  end
  local bz = haut:Add(bouton(nil, L("ex_zone_sel"), function()
    if etat.zone then ex("zone_" .. etat.zone) else MEDIC.Notifier(L("err_zone"), COUL.jaune) end
  end, 230, 30))
  local r = liste(p)
  local version
  r.Think = function(self)
    local f = MEDIC.Fiche
    if not f or f.version == version then return end
    version = f.version
    self:SetText("")
    for _, c in ipairs(f.constats or {}) do
      self:InsertColorChange(120, 180, 255, 255)
      self:AppendText("[" .. c.h .. "] " .. c.titre .. (c.par and ("  (" .. c.par .. ")") or "") .. "\n")
      self:InsertColorChange(230, 230, 230, 255)
      for _, l in ipairs(c.l) do self:AppendText("   • " .. l .. "\n") end
    end
    if #(f.constats or {}) == 0 then self:AppendText(L("bilan_vide")) end
  end
  return p
end

local function ongletGestes(parent, patient, etat)
  local p = vgui.Create("DScrollPanel", parent)
  local boutons = {}
  for _, cat in ipairs(MEDIC.CategoriesGestes) do
    local titre = p:Add("DLabel")
    titre:SetText(L("cat_" .. cat)) titre:SetFont("MedicMoyen") titre:SetTextColor(COUL.jaune)
    titre:Dock(TOP) titre:DockMargin(4, 8, 0, 4) titre:SetTall(26)
    local grille = p:Add("DIconLayout")
    grille:Dock(TOP) grille:SetSpaceX(6) grille:SetSpaceY(6)
    local ids = {}
    for id, G in pairs(MEDIC.Gestes) do if G.cat == cat then ids[#ids + 1] = id end end
    table.sort(ids, function(a, b) return MEDIC.NomTraitement(a) < MEDIC.NomTraitement(b) end)
    for _, id in ipairs(ids) do
      local G = MEDIC.Gestes[id]
      local b = grille:Add(bouton(nil, MEDIC.NomTraitement(id), function()
        local zone, cote = etat.zone, etat.cote
        if G.zone then
          if not zone then MEDIC.Notifier(L("err_zone"), COUL.jaune) return end
          if type(G.zone) == "table" and not table.HasValue(G.zone, zone) then MEDIC.Notifier(L("err_zone_geste"), COUL.jaune) return end
        end
        MEDIC.Action(MEDIC.ACT.GESTE, patient, function()
          net.WriteUInt(MEDIC.GesteIdx[id], 8)
          net.WriteUInt(MEDIC.ZoneIdx[zone or ""] or 0, 3)
          net.WriteUInt(cote == "G" and 1 or cote == "D" and 2 or 0, 2)
        end)
      end, 236, 30))
      b:SetFont("MedicPetit")
      b.Id = id
      boutons[#boutons + 1] = b
      local note = MEDIC.Data.traitements[id] and MEDIC.Data.traitements[id].note
      local zt = G.zone and (type(G.zone) == "table" and table.concat(G.zone, ", ") or L("zone_choix")) or (G.zonefixe or L("zone_global"))
      b:SetTooltip(L("tip_zone", zt) .. ((note and note ~= "") and ("\n" .. note) or ""))
    end
    grille:InvalidateLayout(true)
    grille:SizeToChildren(false, true)
  end
  -- dispositifs en place
  local titre = p:Add("DLabel")
  titre:SetText(L("dispositifs_en_place")) titre:SetFont("MedicMoyen") titre:SetTextColor(COUL.jaune)
  titre:Dock(TOP) titre:DockMargin(4, 12, 0, 4) titre:SetTall(26)
  local zoneDisp = p:Add("DPanel")
  zoneDisp:Dock(TOP) zoneDisp:SetTall(30) zoneDisp.Paint = nil
  local version
  p.Think = function()
    local f = MEDIC.Fiche
    if not f then return end
    for _, b in ipairs(boutons) do
      local G = MEDIC.Gestes[b.Id]
      local actif = false
      for _, c in ipairs(f.cont or {}) do if c.tx == b.Id then actif = true end end
      b.Actif = actif
      b:SetEnabled(peut(b.Id) and true or false)
    end
    if f.version == version then return end
    version = f.version
    zoneDisp:Clear()
    local y = 0
    local items = {}
    for _, d in ipairs(f.disp or {}) do items[#items + 1] = { txt = MEDIC.NomTraitement(d.tx) .. (d.z and (" - " .. MEDIC.NomZone(d.z, d.c)) or "") .. "   " .. d.h .. "  (" .. (d.par or "?") .. ")", cle = d.k } end
    for _, s in ipairs(f.pse or {}) do items[#items + 1] = { txt = "PSE " .. MEDIC.NomTraitement(s.id) .. " " .. s.dose .. " mg/h", cle = "pse:" .. s.id } end
    for _, s in ipairs(f.perfs or {}) do items[#items + 1] = { txt = MEDIC.NomTraitement(s.id) .. " : " .. L("perf_reste", s.reste) } end
    for _, c in ipairs(f.cont or {}) do items[#items + 1] = { txt = "▶ " .. MEDIC.NomTraitement(c.tx) .. (c.z and (" - " .. MEDIC.NomZone(c.z, c.c)) or "") .. "  (" .. (c.nom or "") .. ")" } end
    for _, it in ipairs(items) do
      local l = vgui.Create("DLabel", zoneDisp)
      l:SetText(it.txt) l:SetFont("MedicNormal") l:SetTextColor(COUL.texte) l:SetPos(4, y + 4) l:SetSize(520, 22)
      if it.cle then
        local b = bouton(zoneDisp, L("retirer"), function()
          MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString(it.cle) end)
        end, 90, 24)
        b:SetPos(530, y + 2)
      end
      y = y + 28
    end
    if #items == 0 then
      local l = vgui.Create("DLabel", zoneDisp) l:SetText(L("aucun")) l:SetFont("MedicNormal") l:SetPos(4, 4) l:SetSize(300, 22)
      y = 28
    end
    zoneDisp:SetTall(y + 4)
  end
  return p
end

local function ongletPharma(parent, patient)
  local p = vgui.Create("DPanel", parent) p.Paint = nil
  local gauche = vgui.Create("DListView", p)
  gauche:Dock(LEFT) gauche:SetWide(250) gauche:SetMultiSelect(false)
  gauche:AddColumn(L("medicament"))
  local ids = table.Copy(MEDIC.MedicamentIds)
  table.sort(ids, function(a, b) return MEDIC.NomTraitement(a) < MEDIC.NomTraitement(b) end)
  for _, id in ipairs(ids) do
    local line = gauche:AddLine(MEDIC.NomTraitement(id))
    line.Id = id
  end
  local droite = vgui.Create("DScrollPanel", p)
  droite:Dock(FILL) droite:DockMargin(8, 0, 0, 0)
  local function afficher(id)
    droite:Clear()
    local M = MEDIC.Pharmaco[id]
    local function txt(s, font, col)
      local l = droite:Add("DLabel")
      l:SetText(s) l:SetFont(font or "MedicNormal") l:SetTextColor(col or COUL.texte) l:SetWrap(true) l:SetAutoStretchVertical(true)
      l:Dock(TOP) l:DockMargin(4, 4, 4, 2)
    end
    txt(MEDIC.NomTraitement(id), "MedicTitre", COUL.jaune)
    txt(L("classe") .. " : " .. L("classe_" .. M.classe), "MedicNormal", COUL.gris)
    if M.indic then txt(L("indications") .. " : " .. M.indic) end
    if M.ci then txt(L("precautions") .. " : " .. M.ci, nil, Color(255, 150, 120)) end
    for i, pr in ipairs(M.presentations) do
      local ligne = droite:Add("DPanel")
      ligne:Dock(TOP) ligne:SetTall(36) ligne:DockMargin(4, 6, 4, 0) ligne.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, COUL.panneau) end
      local l = vgui.Create("DLabel", ligne) l:SetText(pr.label) l:SetFont("MedicNormal") l:SetPos(8, 7) l:SetSize(360, 22)
      local x = 380
      for _, v in ipairs(pr.voies) do
        local b = bouton(ligne, v, function()
          MEDIC.Action(MEDIC.ACT.MEDOC, patient, function()
            net.WriteUInt(MEDIC.MedicamentIdx[id], 6)
            net.WriteUInt(i, 4)
            net.WriteUInt(MEDIC.VoieIdx[v], 4)
          end)
        end, 56, 28)
        b:SetPos(x, 4)
        b:SetEnabled(peut(id) and true or false)
        x = x + 60
      end
    end
  end
  gauche.OnRowSelected = function(_, _, line) afficher(line.Id) end
  afficher(ids[1])
  return p
end

local function ongletScope(parent, patient)
  local p = vgui.Create("DPanel", parent) p.Paint = nil
  local barre = vgui.Create("DPanel", p)
  barre:Dock(TOP) barre:SetTall(34) barre.Paint = nil
  local b1 = bouton(barre, L("pni_mesurer"), function() MEDIC.Action(MEDIC.ACT.PNI, patient) end, 150, 30) b1:SetPos(0, 0)
  local b2 = bouton(barre, L("pni_auto"), function() MEDIC.Action(MEDIC.ACT.PNI_AUTO, patient) end, 150, 30) b2:SetPos(156, 0)
  local b3 = bouton(barre, L("epingler"), function()
    MEDIC.Epingle = (MEDIC.Epingle == patient) and nil or patient
  end, 150, 30) b3:SetPos(312, 0)
  b3.Think = function(self) self.Actif = MEDIC.Epingle == patient end
  local defib = MEDIC.CreerDefib(p, patient)
  defib:Dock(BOTTOM) defib:SetTall(160) defib:DockMargin(0, 6, 0, 0)
  local sc = MEDIC.CreerScope(p, patient)
  sc:Dock(FILL)
  return p
end

local function ongletImagerie(parent, patient)
  local p = vgui.Create("DScrollPanel", parent)
  local l = p:Add("DLabel")
  l:SetText(L("img_echo_titre")) l:SetFont("MedicTitre") l:SetTextColor(COUL.jaune) l:Dock(TOP) l:SetTall(30)
  local info = p:Add("DLabel")
  info:SetText(L("img_echo_info")) info:SetWrap(true) info:SetAutoStretchVertical(true) info:SetFont("MedicNormal") info:Dock(TOP)
  local g = p:Add("DIconLayout")
  g:Dock(TOP) g:SetSpaceX(6) g:SetSpaceY(6) g:DockMargin(0, 8, 0, 0)
  g:Add(bouton(nil, "eFAST", function() MEDIC.Imaging.Request(patient, "echo", { "thorax", "abdomen", "bassin" }) end, 160, 32))
  for _, z in ipairs(MEDIC.Zones) do
    g:Add(bouton(nil, L("echo_de", MEDIC.NomZone(z)), function() MEDIC.Imaging.Request(patient, "echo", { z }) end, 160, 32))
  end
  g:InvalidateLayout(true) g:SizeToChildren(false, true)
  local h = p:Add("DLabel")
  h:SetText(L("img_hopital_info")) h:SetWrap(true) h:SetAutoStretchVertical(true) h:SetFont("MedicNormal") h:Dock(TOP) h:DockMargin(0, 16, 0, 0)
  h:SetTextColor(COUL.gris)
  return p
end

local function ongletJournal(parent)
  local r = liste(parent)
  local version
  r.Think = function(self)
    local f = MEDIC.Fiche
    if not f or f.version == version then return end
    version = f.version
    self:SetText("")
    for _, j in ipairs(f.journal or {}) do
      self:InsertColorChange(150, 150, 150, 255)
      self:AppendText("[" .. j.h .. "] ")
      self:InsertColorChange(230, 230, 230, 255)
      self:AppendText(j.t)
      if j.a then self:InsertColorChange(120, 180, 255, 255) self:AppendText("  — " .. j.a) end
      self:AppendText("\n")
    end
  end
  return r
end

---------------------------------------------------------------------------
-- Fenêtre principale
---------------------------------------------------------------------------
function MEDIC.OuvrirMenu(ent)
  local patient = ent
  if not IsValid(patient) then return end
  if not patient:IsPlayer() then patient = ent:GetNWEntity("MedicProprio") end
  if not IsValid(patient) then return end
  if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
  MEDIC.Ouvrir(patient)
  local etat = { zone = nil, cote = nil }
  local fr = vgui.Create("DFrame")
  MEDIC.Menu = fr
  fr:SetSize(math.min(ScrW() - 40, 1280), math.min(ScrH() - 40, 800))
  fr:Center()
  fr:SetTitle("")
  fr:MakePopup()
  fr.Paint = function(self, w, h)
    draw.RoundedBox(6, 0, 0, w, h, COUL.fond)
    draw.SimpleText(L("fiche_titre", patient:IsValid() and patient:Nick() or "?"), "MedicTitre", 12, 6, COUL.texte)
    local f = MEDIC.Fiche
    if f and f.transport then draw.SimpleText(L("transport_par", f.transport), "MedicNormal", 420, 12, COUL.jaune) end
  end
  fr.OnRemove = function()
    if MEDIC.Epingle ~= patient then MEDIC.Ouvrir(NULL) end
  end

  local gauche = vgui.Create("DPanel", fr)
  gauche:SetPos(10, 44) gauche:SetSize(220, fr:GetTall() - 54)
  gauche.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, COUL.panneau) end
  local sil = creerSilhouette(gauche, etat)
  sil:SetPos(10, 10)
  local lz = vgui.Create("DLabel", gauche)
  lz:SetPos(10, 416) lz:SetSize(200, 40) lz:SetFont("MedicNormal") lz:SetWrap(true)
  lz.Think = function(self)
    self:SetText(etat.zone and (L("zone_sel") .. " : " .. MEDIC.NomZone(etat.zone, etat.cote)) or L("zone_aucune"))
  end
  local bTr = bouton(gauche, L("transporter"), function() MEDIC.Action(MEDIC.ACT.TRANSPORT, patient) end, 200, 30)
  bTr:SetPos(10, 470)
  local bStop = bouton(gauche, L("stop_action"), function() MEDIC.Action(MEDIC.ACT.STOP, patient) end, 200, 30)
  bStop:SetPos(10, 506)

  local sheet = vgui.Create("DPropertySheet", fr)
  sheet:SetPos(240, 40) sheet:SetSize(fr:GetWide() - 250, fr:GetTall() - 50)
  sheet:AddSheet(L("onglet_bilan"), ongletBilan(sheet, patient, etat), "icon16/heart.png")
  sheet:AddSheet(L("onglet_gestes"), ongletGestes(sheet, patient, etat), "icon16/bandaid.png")
  sheet:AddSheet(L("onglet_pharma"), ongletPharma(sheet, patient), "icon16/pill.png")
  sheet:AddSheet(L("onglet_scope"), ongletScope(sheet, patient), "icon16/chart_line.png")
  if peut("echo") then sheet:AddSheet(L("onglet_imagerie"), ongletImagerie(sheet, patient), "icon16/image.png") end
  sheet:AddSheet(L("onglet_journal"), ongletJournal(sheet), "icon16/book.png")
  fr.Think = function()
    if not IsValid(patient) or not patient:Alive() then fr:Remove() end
  end
end

---------------------------------------------------------------------------
-- Menu des appareils d'hôpital (radio, scanner, IRM, bloc)
---------------------------------------------------------------------------
net.Receive("MEDIC_Appareil", function()
  local ent = net.ReadEntity()
  local exam = net.ReadString()
  local n = net.ReadUInt(5)
  local patients = {}
  for i = 1, n do patients[i] = net.ReadEntity() end
  local fr = vgui.Create("DFrame")
  fr:SetSize(560, 420) fr:Center() fr:MakePopup()
  fr:SetTitle(exam == "bloc" and L("bloc_titre") or MEDIC.Data.imagerie.examens[exam].nom)
  if n == 0 then
    local l = vgui.Create("DLabel", fr) l:SetText(L("app_aucun_patient")) l:Dock(FILL) l:SetFont("MedicNormal") l:SetContentAlignment(5)
    return
  end
  local choisi = patients[1]
  local lst = vgui.Create("DListView", fr)
  lst:Dock(LEFT) lst:SetWide(200) lst:AddColumn(L("patient"))
  for _, p in ipairs(patients) do if IsValid(p) then lst:AddLine(p:Nick()).P = p end end
  lst.OnRowSelected = function(_, _, line) choisi = line.P end
  local d = vgui.Create("DScrollPanel", fr) d:Dock(FILL) d:DockMargin(8, 0, 0, 0)
  if exam == "bloc" then
    local b = bouton(d, L("bloc_operer"), function()
      if IsValid(choisi) then
        MEDIC.Action(MEDIC.ACT.GESTE, choisi, function()
          net.WriteUInt(MEDIC.GesteIdx.bloc, 8) net.WriteUInt(0, 3) net.WriteUInt(0, 2)
        end)
        fr:Remove()
      end
    end, 300, 36)
    b:Dock(TOP)
    local info = d:Add("DLabel") info:SetText(L("bloc_info")) info:SetWrap(true) info:SetAutoStretchVertical(true) info:Dock(TOP) info:DockMargin(0, 8, 0, 0)
    return
  end
  local E = MEDIC.Data.imagerie.examens[exam]
  if exam == "scanner" then
    local b = d:Add(bouton(nil, L("bodyscan"), function()
      if IsValid(choisi) then MEDIC.Imaging.Request(choisi, exam, E.bodyscan) fr:Remove() end
    end, 300, 34))
    b:Dock(TOP) b:DockMargin(0, 0, 0, 6)
  end
  for _, z in ipairs(MEDIC.Zones) do
    if E.zones[z] then
      local b = d:Add(bouton(nil, MEDIC.NomZone(z), function()
        if IsValid(choisi) then MEDIC.Imaging.Request(choisi, exam, { z }) fr:Remove() end
      end, 300, 32))
      b:Dock(TOP) b:DockMargin(0, 0, 0, 4)
    end
  end
  local note = d:Add("DLabel") note:SetText(E.note or "") note:SetWrap(true) note:SetAutoStretchVertical(true) note:Dock(TOP) note:DockMargin(0, 8, 0, 0)
end)
