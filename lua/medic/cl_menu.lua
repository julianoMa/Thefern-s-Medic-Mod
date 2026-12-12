--[[---------------------------------------------------------------------------
  Fiche patient (interface du soignant), version simple :
  - en haut : le patient, et la barre de l'action en cours (avec Annuler)
  - à gauche : la silhouette ; cliquer une zone filtre les gestes
  - 4 onglets : Examiner, Soigner, Médicaments, Moniteur (+ Journal)
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local COUL = {
  fond = Color(24, 26, 30, 252), panneau = Color(34, 37, 43), carte = Color(44, 48, 56), survol = Color(58, 64, 76),
  texte = Color(235, 235, 235), gris = Color(140, 145, 155), rouge = Color(220, 60, 60), vert = Color(70, 190, 110),
  bleu = Color(70, 150, 255), jaune = Color(255, 200, 60), desactive = Color(36, 38, 42),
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
local function occupe()
  return LocalPlayer():GetNWFloat("MedicActFin", 0) > CurTime()
end

-- Bouton plat. style : nil, "vert" (en place), "rouge" (danger), "bleu" (principal)
local function bouton(parent, txt, fn, w, h, style)
  local b = vgui.Create("DButton", parent)
  b:SetText("")
  b:SetSize(w or 180, h or 34)
  b.Texte = txt
  b.Style = style
  b.Paint = function(self, ww, hh)
    local actif = self:IsEnabled()
    local c = actif and (self:IsHovered() and COUL.survol or COUL.carte) or COUL.desactive
    if self.Style == "vert" then c = actif and Color(40, 90, 60) or Color(30, 50, 40)
    elseif self.Style == "rouge" then c = self:IsHovered() and Color(170, 50, 50) or Color(130, 40, 40)
    elseif self.Style == "bleu" then c = self:IsHovered() and Color(60, 130, 230) or Color(45, 105, 200) end
    draw.RoundedBox(6, 0, 0, ww, hh, c)
    draw.SimpleText(self.Texte, self.Police or "MedicNormal", 10, hh / 2, actif and COUL.texte or COUL.gris, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if self.Droite then draw.SimpleText(self.Droite, "MedicPetit", ww - 10, hh / 2, COUL.gris, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
  end
  b.DoClick = function(self)
    if fn then fn(self) end
    surface.PlaySound("ui/buttonclick.wav")
  end
  return b
end

local function titre(parent, txt)
  local l = vgui.Create("DLabel", parent)
  l:SetText(txt) l:SetFont("MedicMoyen") l:SetTextColor(COUL.jaune)
  l:Dock(TOP) l:DockMargin(4, 10, 0, 4) l:SetTall(26)
  return l
end

local function aide(parent, txt)
  local l = vgui.Create("DLabel", parent)
  l:SetText(txt) l:SetFont("MedicNormal") l:SetTextColor(COUL.gris) l:SetWrap(true) l:SetAutoStretchVertical(true)
  l:Dock(TOP) l:DockMargin(4, 4, 4, 4)
  return l
end

-- Grille de boutons qui s'adapte à la largeur
local function grille(parent)
  local g = vgui.Create("DIconLayout", parent)
  g:Dock(TOP) g:SetSpaceX(6) g:SetSpaceY(6) g:DockMargin(4, 0, 4, 0)
  return g
end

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
-- Barre de l'action en cours (affichée dans la fiche ET à l'écran)
---------------------------------------------------------------------------
local function barreAction(parent, patient)
  local p = vgui.Create("DPanel", parent)
  p:SetTall(44)
  p.Paint = function(self, w, h)
    local ply = LocalPlayer()
    local fin = ply:GetNWFloat("MedicActFin", 0)
    local now = CurTime()
    draw.RoundedBox(6, 0, 0, w, h, COUL.panneau)
    if fin > now then
      local debut = ply:GetNWFloat("MedicActDebut", now)
      local f = math.Clamp((now - debut) / math.max(fin - debut, 0.01), 0, 1)
      draw.RoundedBox(6, 0, 0, (w - 130) * f, h, Color(45, 105, 200))
      draw.SimpleText(ply:GetNWString("MedicActNom", "") .. "   " .. math.ceil(fin - now) .. " s", "MedicMoyen", 12, h / 2, COUL.texte, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
      local f = MEDIC.Fiche
      local cont
      for _, c in ipairs(f and f.cont or {}) do if c.nom == ply:Nick() then cont = c end end
      if cont then
        local pulse = (math.sin(now * 4) + 1) / 2
        draw.RoundedBox(6, 0, 0, w - 130, h, Color(45 + 30 * pulse, 105, 200))
        draw.SimpleText(L("en_cours", MEDIC.NomTraitement(cont.tx)), "MedicMoyen", 12, h / 2, COUL.texte, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
      else
        draw.SimpleText(L("pret"), "MedicNormal", 12, h / 2, COUL.gris, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
      end
    end
  end
  local b = bouton(p, L("annuler"), function() MEDIC.Action(MEDIC.ACT.STOP, patient) end, 120, 36, "rouge")
  p.PerformLayout = function(self, w, h) b:SetPos(w - 124, 4) end
  b.Think = function(self)
    local actif = occupe()
    for _, c in ipairs(MEDIC.Fiche and MEDIC.Fiche.cont or {}) do if c.nom == LocalPlayer():Nick() then actif = true end end
    self:SetVisible(actif)
  end
  return p
end

---------------------------------------------------------------------------
-- Onglet Examiner
---------------------------------------------------------------------------
local function ongletExaminer(parent, patient, etat)
  local p = vgui.Create("DPanel", parent) p.Paint = nil
  local haut = vgui.Create("DPanel", p) haut:Dock(TOP) haut:SetTall(170) haut.Paint = nil
  local g = grille(haut)
  local function ex(id) MEDIC.Action(MEDIC.ACT.EXAMEN, patient, function() net.WriteString(id) end) end
  local ordre = { "conscience", "va", "ventilation", "circulation", "neuro", "douleur", "temperature", "glycemie", "brulures" }
  for i, id in ipairs(ordre) do
    local lettre = ({ "A", "A", "B", "C", "D" })[i]
    local b = g:Add(bouton(nil, (lettre and (lettre .. "  ") or "") .. L("ex_" .. id), function() ex(id) end, 190, 34))
    b.Think = function(self) self:SetEnabled(not occupe()) end
  end
  local bz = g:Add(bouton(nil, "", function()
    if etat.zone then ex("zone_" .. etat.zone) else MEDIC.Notifier(L("err_zone"), COUL.jaune) end
  end, 390, 34, "bleu"))
  bz.Think = function(self)
    self.Texte = etat.zone and L("examiner_zone", MEDIC.NomZone(etat.zone, etat.cote)) or L("examiner_zone_choisir")
    self:SetEnabled(not occupe())
  end
  local r = vgui.Create("RichText", p)
  r:Dock(FILL) r:DockMargin(4, 6, 4, 4)
  r.Paint = function(_, w, h) draw.RoundedBox(6, 0, 0, w, h, Color(16, 17, 20)) end
  r.PerformLayout = function(self) self:SetFontInternal("MedicNormal") end
  local version
  r.Think = function(self)
    local f = MEDIC.Fiche
    if not f or f.version == version then return end
    version = f.version
    self:SetText("")
    for _, c in ipairs(f.constats or {}) do
      self:InsertColorChange(110, 170, 255, 255)
      self:AppendText(c.titre .. "   [" .. c.h .. "]\n")
      self:InsertColorChange(235, 235, 235, 255)
      for _, l in ipairs(c.l) do self:AppendText("    " .. l .. "\n") end
      self:AppendText("\n")
    end
    if #(f.constats or {}) == 0 then self:InsertColorChange(140, 145, 155, 255) self:AppendText(L("bilan_vide")) end
  end
  return p
end

---------------------------------------------------------------------------
-- Onglet Soigner : seulement les gestes possibles sur la zone choisie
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

local function envoyerGeste(patient, id, zone, cote)
  MEDIC.Action(MEDIC.ACT.GESTE, patient, function()
    net.WriteUInt(MEDIC.GesteIdx[id], 8)
    net.WriteUInt(MEDIC.ZoneIdx[zone or ""] or 0, 3)
    net.WriteUInt(cote == "G" and 1 or cote == "D" and 2 or 0, 2)
  end)
end

local function ongletSoigner(parent, patient, etat)
  local p = vgui.Create("DScrollPanel", parent)
  local cle, version
  p.Think = function()
    local f = MEDIC.Fiche
    local k = tostring(etat.zone) .. tostring(etat.cote) .. tostring(f and f.version)
    if k == cle then return end
    cle = k
    p:Clear()
    local function section(nomSection, zone, cote)
      local ids = {}
      for id, G in pairs(MEDIC.Gestes) do
        if not MONITO[id] and gesteDispoSur(G, zone) then ids[#ids + 1] = id end
      end
      table.sort(ids, function(a, b)
        local ca, cb = MEDIC.Gestes[a].cat, MEDIC.Gestes[b].cat
        if ca ~= cb then return (table.KeyFromValue(MEDIC.CategoriesGestes, ca) or 0) < (table.KeyFromValue(MEDIC.CategoriesGestes, cb) or 0) end
        return MEDIC.NomTraitement(a) < MEDIC.NomTraitement(b)
      end)
      if #ids == 0 then return end
      titre(p, nomSection)
      local g = grille(p)
      for _, id in ipairs(ids) do
        local G = MEDIC.Gestes[id]
        local z = G.zonefixe or zone
        local c = (z and MEDIC.ZoneACote(z)) and cote or nil
        local d = G.dispo and enPlace(id, z, c)
        local en = G.continu and enCours(id)
        local style = (d or en) and "vert" or nil
        local b = g:Add(bouton(nil, MEDIC.NomTraitement(id), function()
          if d then MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString(d.k) end)
          else envoyerGeste(patient, id, z, c) end
        end, 270, 36, style))
        b.Droite = d and (L("retirer") .. "  " .. d.h) or en and L("arreter") or (C.DureeGestes[id] and (C.DureeGestes[id] .. " s")) or nil
        local note = MEDIC.Data.traitements[id] and MEDIC.Data.traitements[id].note
        if note and note ~= "" then b:SetTooltip(note) end
        b.Think = function(self) self:SetEnabled(peut(id) and (not occupe()) and true or false) end
      end
      g:InvalidateLayout(true) g:SizeToChildren(false, true)
    end
    if etat.zone then
      section(L("gestes_zone", MEDIC.NomZone(etat.zone, etat.cote)), etat.zone, etat.cote)
    else
      aide(p, L("soigner_aide"))
    end
    section(L("gestes_global"), nil, nil)
    -- perfusions et PSE en cours
    local items = {}
    for _, s in ipairs(f and f.pse or {}) do items[#items + 1] = s end
    if #items > 0 or #(f and f.perfs or {}) > 0 then
      titre(p, L("perfusions"))
      local g = grille(p)
      for _, s in ipairs(f.pse or {}) do
        local b = g:Add(bouton(nil, "PSE " .. MEDIC.NomTraitement(s.id) .. " " .. s.dose .. " mg/h", function()
          MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString("pse:" .. s.id) end)
        end, 360, 34, "vert"))
        b.Droite = L("arreter")
      end
      for _, s in ipairs(f.perfs or {}) do
        local b = g:Add(bouton(nil, MEDIC.NomTraitement(s.id), nil, 360, 34, "vert"))
        b.Droite = L("perf_reste", s.reste)
      end
      g:InvalidateLayout(true) g:SizeToChildren(false, true)
    end
  end
  return p
end

---------------------------------------------------------------------------
-- Onglet Médicaments : une carte par produit, un bouton par dose et voie
---------------------------------------------------------------------------
local function abordPose()
  for _, d in ipairs(MEDIC.Fiche and MEDIC.Fiche.disp or {}) do if d.tx == "vvp" or d.tx == "vio" then return d.tx end end
end

local function ongletMedicaments(parent, patient)
  local p = vgui.Create("DScrollPanel", parent)
  local info = aide(p, "")
  info.Think = function(self)
    local a = abordPose()
    self:SetText(a and L("abord_ok", MEDIC.NomTraitement(a)) or L("abord_aucun"))
    self:SetTextColor(a and COUL.vert or COUL.jaune)
  end
  local ids = table.Copy(MEDIC.MedicamentIds)
  table.sort(ids, function(a, b) return MEDIC.NomTraitement(a) < MEDIC.NomTraitement(b) end)
  for _, id in ipairs(ids) do
    local M = MEDIC.Pharmaco[id]
    local carte = vgui.Create("DPanel", p)
    carte:Dock(TOP) carte:DockMargin(4, 4, 4, 4)
    local nb = 0
    for _, pr in ipairs(M.presentations) do nb = nb + #pr.voies end
    carte:SetTall(64 + math.ceil(nb / 4) * 40)
    carte.Paint = function(_, w, h)
      draw.RoundedBox(6, 0, 0, w, h, COUL.panneau)
      draw.SimpleText(MEDIC.NomTraitement(id), "MedicMoyen", 10, 6, COUL.texte)
      draw.SimpleText(MEDIC.IndicMedoc(id), "MedicPetit", 10, 34, COUL.gris)
    end
    if MEDIC.CIMedoc(id) then carte:SetTooltip(MEDIC.CIMedoc(id)) end
    local g = vgui.Create("DIconLayout", carte)
    g:SetPos(10, 56) g:SetSpaceX(6) g:SetSpaceY(6)
    carte.PerformLayout = function(self, w) g:SetWide(w - 20) end
    for i, pr in ipairs(M.presentations) do
      for _, v in ipairs(pr.voies) do
        local lib = MEDIC.LabelPres(id, i):gsub("%s*%(.-%)", "")
        local b = g:Add(bouton(nil, lib .. "  " .. v, function()
          MEDIC.Action(MEDIC.ACT.MEDOC, patient, function()
            net.WriteUInt(MEDIC.MedicamentIdx[id], 6) net.WriteUInt(i, 4) net.WriteUInt(MEDIC.VoieIdx[v], 4)
          end)
        end, 250, 34))
        b:SetTooltip(MEDIC.LabelPres(id, i))
        b.Think = function(self)
          local besoin = MEDIC.VoiesVasculaires[v]
          local ok = peut(id) and not occupe()
          if besoin and abordPose() == nil then ok = false end
          self:SetEnabled(ok and true or false)
        end
      end
    end
  end
  return p
end

---------------------------------------------------------------------------
-- Onglet Moniteur : brancher, puis scope + défibrillateur
---------------------------------------------------------------------------
local function ongletMoniteur(parent, patient)
  local p = vgui.Create("DPanel", parent) p.Paint = nil
  local barre = vgui.Create("DPanel", p)
  barre:Dock(TOP) barre:SetTall(40) barre.Paint = nil
  local x = 0
  local function bt(txt, w, fn, think)
    local b = bouton(barre, txt, fn, w, 36)
    b:SetPos(x, 0) x = x + w + 6
    if think then b.Think = think end
    return b
  end
  for _, id in ipairs({ "scope", "electrodes_defib", "capno", "sonde_temp" }) do
    bt(MEDIC.NomTraitement(id), 170, function(self)
      local d = enPlace(id)
      if d then MEDIC.Action(MEDIC.ACT.RETIRER, patient, function() net.WriteString(d.k) end)
      else envoyerGeste(patient, id) end
    end, function(self)
      local d = enPlace(id)
      self.Style = d and "vert" or nil
      self.Droite = d and "✓" or nil
      self:SetEnabled(peut(id) and not occupe() and true or false)
    end)
  end
  local barre2 = vgui.Create("DPanel", p)
  barre2:Dock(TOP) barre2:SetTall(40) barre2.Paint = nil barre2:DockMargin(0, 4, 0, 0)
  local x2 = 0
  local function bt2(txt, w, fn, think)
    local b = bouton(barre2, txt, fn, w, 36)
    b:SetPos(x2, 0) x2 = x2 + w + 6
    if think then b.Think = think end
  end
  bt2(L("pni_mesurer"), 170, function() MEDIC.Action(MEDIC.ACT.PNI, patient) end)
  bt2(L("pni_auto"), 170, function() MEDIC.Action(MEDIC.ACT.PNI_AUTO, patient) end, function(self)
    self.Style = (MEDIC.Fiche and MEDIC.Fiche.pni_auto) and "vert" or nil
  end)
  bt2(L("epingler"), 170, function() MEDIC.Epingle = (MEDIC.Epingle == patient) and nil or patient end, function(self)
    self.Style = (MEDIC.Epingle == patient) and "vert" or nil
  end)
  local defib = MEDIC.CreerDefib(p, patient)
  defib:Dock(BOTTOM) defib:SetTall(160) defib:DockMargin(0, 6, 0, 0)
  local sc = MEDIC.CreerScope(p, patient)
  sc:Dock(FILL) sc:DockMargin(0, 6, 0, 0)
  return p
end

local function ongletImagerie(parent, patient)
  local p = vgui.Create("DScrollPanel", parent)
  aide(p, L("img_echo_info"))
  local g = grille(p)
  g:Add(bouton(nil, "eFAST", function() MEDIC.Imaging.Request(patient, "echo", { "thorax", "abdomen", "bassin" }) end, 200, 36, "bleu"))
  for _, z in ipairs(MEDIC.Zones) do
    g:Add(bouton(nil, L("echo_de", MEDIC.NomZone(z)), function() MEDIC.Imaging.Request(patient, "echo", { z }) end, 200, 36))
  end
  g:InvalidateLayout(true) g:SizeToChildren(false, true)
  aide(p, L("img_hopital_info"))
  return p
end

local function ongletJournal(parent)
  local r = vgui.Create("RichText", parent)
  r.Paint = function(_, w, h) draw.RoundedBox(6, 0, 0, w, h, Color(16, 17, 20)) end
  r.PerformLayout = function(self) self:SetFontInternal("MedicNormal") end
  local version
  r.Think = function(self)
    local f = MEDIC.Fiche
    if not f or f.version == version then return end
    version = f.version
    self:SetText("")
    for _, j in ipairs(f.journal or {}) do
      self:InsertColorChange(140, 145, 155, 255) self:AppendText(j.h .. "  ")
      self:InsertColorChange(235, 235, 235, 255) self:AppendText(j.t)
      if j.a then self:InsertColorChange(110, 170, 255, 255) self:AppendText("  — " .. j.a) end
      self:AppendText("\n")
    end
  end
  return r
end

---------------------------------------------------------------------------
-- Fenêtre
---------------------------------------------------------------------------
-- Dossier complet (fenêtre). onglet : "examiner", "soigner", "pharma", "scope", "imagerie", "journal"
function MEDIC.OuvrirDossier(ent, onglet)
  local patient = MEDIC.PatientDe(ent)
  if not IsValid(patient) then return end
  if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
  MEDIC.Ouvrir(patient)
  local etat = { zone = nil, cote = nil }
  local fr = vgui.Create("DFrame")
  MEDIC.Menu = fr
  fr:SetSize(math.min(ScrW() - 40, 1240), math.min(ScrH() - 40, 820))
  fr:Center()
  fr:SetTitle("")
  fr:ShowCloseButton(false)
  fr:MakePopup()
  fr.Paint = function(self, w, h)
    draw.RoundedBox(8, 0, 0, w, h, COUL.fond)
    draw.SimpleText(MEDIC.Nom(patient), "MedicTitre", 16, 12, COUL.texte)
    local f = MEDIC.Fiche
    local s = {}
    if f and f.sol then s[#s + 1] = L("etat_sol") end
    if f and f.transport then s[#s + 1] = L("transport_par", f.transport) end
    draw.SimpleText(table.concat(s, "  ·  "), "MedicNormal", 16, 42, COUL.gris)
  end
  fr.OnRemove = function()
    local flot = MEDIC.Abonne == patient
    if MEDIC.Epingle ~= patient and not flot then MEDIC.Ouvrir(NULL) end
  end
  fr.Think = function() if not MEDIC.EnVie(patient) then fr:Remove() end end
  local fermer = bouton(fr, L("fermer"), function() fr:Remove() end, 100, 34)
  fermer:SetPos(fr:GetWide() - 112, 12)

  local barre = barreAction(fr, patient)
  barre:SetPos(250, 12) barre:SetSize(fr:GetWide() - 250 - 124, 44)

  local gauche = vgui.Create("DPanel", fr)
  gauche:SetPos(12, 70) gauche:SetSize(220, fr:GetTall() - 82)
  gauche.Paint = function(_, w, h) draw.RoundedBox(6, 0, 0, w, h, COUL.panneau) end
  local sil = creerSilhouette(gauche, etat)
  sil:SetPos(10, 10)
  local lz = vgui.Create("DLabel", gauche)
  lz:SetPos(10, 414) lz:SetSize(200, 44) lz:SetFont("MedicNormal") lz:SetWrap(true) lz:SetTextColor(COUL.texte)
  lz.Think = function(self)
    self:SetText(etat.zone and MEDIC.NomZone(etat.zone, etat.cote) or L("zone_aucune"))
  end
  local bTout = bouton(gauche, L("corps_entier"), function() etat.zone, etat.cote = nil, nil end, 200, 34)
  bTout:SetPos(10, 462)
  local bTr = bouton(gauche, L("transporter"), function() MEDIC.Action(MEDIC.ACT.TRANSPORT, patient) end, 200, 34)
  bTr:SetPos(10, 502)

  local sheet = vgui.Create("DPropertySheet", fr)
  sheet:SetPos(244, 66) sheet:SetSize(fr:GetWide() - 256, fr:GetTall() - 78)
  sheet:SetFadeTime(0)
  local tabs = {}
  tabs.examiner = sheet:AddSheet("  " .. L("onglet_examiner") .. "  ", ongletExaminer(sheet, patient, etat), "icon16/zoom.png")
  tabs.soigner = sheet:AddSheet("  " .. L("onglet_soigner") .. "  ", ongletSoigner(sheet, patient, etat), "icon16/bandaid.png")
  tabs.pharma = sheet:AddSheet("  " .. L("onglet_pharma") .. "  ", ongletMedicaments(sheet, patient), "icon16/pill.png")
  tabs.scope = sheet:AddSheet("  " .. L("onglet_scope") .. "  ", ongletMoniteur(sheet, patient), "icon16/heart.png")
  if peut("echo") then tabs.imagerie = sheet:AddSheet("  " .. L("onglet_imagerie") .. "  ", ongletImagerie(sheet, patient), "icon16/image.png") end
  tabs.journal = sheet:AddSheet("  " .. L("onglet_journal") .. "  ", ongletJournal(sheet), "icon16/book.png")
  if onglet and tabs[onglet] then sheet:SetActiveTab(tabs[onglet].Tab) end
  for _, it in ipairs(sheet.Items) do
    it.Tab.Paint = function(self, w, h)
      local actif = sheet:GetActiveTab() == self
      draw.RoundedBoxEx(6, 0, 0, w, h, actif and COUL.panneau or COUL.carte, true, true, false, false)
    end
    it.Tab:SetFont("MedicNormal")
    it.Tab:SetTextColor(COUL.texte)
  end
  sheet.Paint = function(_, w, h) draw.RoundedBox(6, 0, 20, w, h - 20, COUL.panneau) end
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
  fr:SetTitle(exam == "bloc" and L("bloc_titre") or MEDIC.CR(MEDIC.Data.imagerie.examens[exam].nom))
  if n == 0 then
    local l = vgui.Create("DLabel", fr) l:SetText(L("app_aucun_patient")) l:Dock(FILL) l:SetFont("MedicNormal") l:SetContentAlignment(5)
    return
  end
  local choisi = patients[1]
  local lst = vgui.Create("DListView", fr)
  lst:Dock(LEFT) lst:SetWide(200) lst:AddColumn(L("patient"))
  for _, p in ipairs(patients) do if IsValid(p) then lst:AddLine(MEDIC.Nom(p)).P = p end end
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
  local note = d:Add("DLabel") note:SetText(MEDIC.CR(E.note or "")) note:SetWrap(true) note:SetAutoStretchVertical(true) note:Dock(TOP) note:DockMargin(0, 8, 0, 0)
end)
