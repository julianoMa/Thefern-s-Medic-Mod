--[[---------------------------------------------------------------------------
  Débriefing (client) : score, délais clés, points gagnés / perdus, chronologie.
  Bouton pour copier un résumé texte (à coller sur Discord).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local L = MEDIC.L

local COUL = {
  fond = Color(18, 20, 24, 250), carte = Color(32, 35, 42), texte = Color(235, 235, 235), gris = Color(140, 145, 155),
  bon = Color(70, 200, 110), moyen = Color(255, 190, 60), mauvais = Color(230, 70, 70), bleu = Color(90, 160, 255),
}
local TYPES = {
  blessure = Color(230, 90, 90), geste = Color(110, 180, 255), medoc = Color(190, 140, 255), examen = Color(160, 200, 220),
  choc = Color(255, 220, 60), acr = Color(255, 60, 60), racs = Color(80, 230, 120), deces = Color(200, 40, 40),
  erreur = Color(255, 120, 60), echec = Color(255, 150, 90), controle = Color(80, 230, 120), gueri = Color(80, 200, 120),
}

local function mmss(s)
  if not s then return "—" end
  s = math.max(0, math.Round(s))
  return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function resume(d)
  local t = { string.format("[Medic] %s · %s %d/100 (%s) · %s · %s", d.nom, L("db_score"), d.score, d.mention, L("db_issue_" .. d.issue), mmss(d.duree)) }
  for _, k in ipairs(d.kpis) do t[#t + 1] = string.format("  %s : %s", L(k.k), mmss(k.v)) end
  for _, l in ipairs(d.lignes) do t[#t + 1] = string.format("  %s%d  %s", l.p >= 0 and "+" or "", l.p, l.txt) end
  return table.concat(t, "\n")
end

local function ouvrir(d)
  if IsValid(MEDIC.FenDebrief) then MEDIC.FenDebrief:Remove() end
  local fr = vgui.Create("DFrame")
  MEDIC.FenDebrief = fr
  fr:SetSize(math.min(ScrW() - 40, 1000), math.min(ScrH() - 40, 720))
  fr:Center()
  fr:SetTitle("")
  fr:MakePopup()
  local col = d.score >= 85 and COUL.bon or d.score >= 50 and COUL.moyen or COUL.mauvais
  fr.Paint = function(_, w, h)
    draw.RoundedBox(10, 0, 0, w, h, COUL.fond)
    draw.SimpleText(L("db_titre"), "MedicPetit", 20, 14, COUL.gris)
    draw.SimpleText(d.nom, "MedicTitre", 20, 30, COUL.texte)
    draw.SimpleText(L("db_issue_" .. d.issue) .. "  ·  " .. L("db_duree", mmss(d.duree)) .. "  ·  " .. table.concat(d.soignants or {}, ", "),
      "MedicNormal", 20, 68, COUL.gris)
    draw.RoundedBox(10, w - 190, 14, 170, 80, COUL.carte)
    draw.SimpleText(d.score, "MedicTitre", w - 120, 54, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    draw.SimpleText("/100", "MedicNormal", w - 116, 62, COUL.gris, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(d.mention, "MedicTitre", w - 36, 54, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
  end

  -- délais clés
  local kp = vgui.Create("DPanel", fr)
  kp:SetPos(20, 104) kp:SetSize(fr:GetWide() - 40, 84)
  kp.Paint = function(_, w, h)
    local n = math.max(#d.kpis, 1)
    local lw = (w - (n - 1) * 8) / n
    for i, k in ipairs(d.kpis) do
      local x = (i - 1) * (lw + 8)
      draw.RoundedBox(8, x, 0, lw, h, COUL.carte)
      draw.SimpleText(L(k.k), "MedicPetit", x + 10, 10, COUL.gris)
      draw.SimpleText(mmss(k.v), "MedicTitre", x + 10, 30, COUL[k.e] or COUL.texte)
    end
  end

  -- points
  local gauche = vgui.Create("DScrollPanel", fr)
  gauche:SetPos(20, 200) gauche:SetSize(fr:GetWide() * 0.45 - 20, fr:GetTall() - 260)
  gauche.Paint = function(_, w, h) draw.RoundedBox(8, 0, 0, w, h, COUL.carte) end
  for _, l in ipairs(d.lignes) do
    local lab = gauche:Add("DLabel")
    lab:Dock(TOP) lab:DockMargin(10, 6, 10, 0)
    lab:SetFont("MedicNormal") lab:SetWrap(true) lab:SetAutoStretchVertical(true)
    local pts = l.m and (l.p .. "/" .. l.m) or tostring(l.p)
    lab:SetText(pts .. "   " .. l.txt)
    lab:SetTextColor(l.p < 0 and COUL.mauvais or (l.m and l.p >= l.m and COUL.bon) or (l.p > 0 and COUL.moyen) or COUL.mauvais)
  end

  -- chronologie
  local droite = vgui.Create("RichText", fr)
  droite:SetPos(fr:GetWide() * 0.45 + 10, 200) droite:SetSize(fr:GetWide() * 0.55 - 30, fr:GetTall() - 260)
  droite.Paint = function(_, w, h) draw.RoundedBox(8, 0, 0, w, h, COUL.carte) end
  droite.PerformLayout = function(self) self:SetFontInternal("MedicNormal") end
  for _, e in ipairs(d.ev or {}) do
    local c = TYPES[e.typ] or COUL.texte
    droite:InsertColorChange(140, 145, 155, 255) droite:AppendText(" " .. mmss(e.t) .. "   ")
    droite:InsertColorChange(c.r, c.g, c.b, 255) droite:AppendText(e.txt)
    if e.par then droite:InsertColorChange(140, 145, 155, 255) droite:AppendText("  — " .. e.par) end
    droite:AppendText("\n")
  end

  local function bouton(txt, x, fn)
    local b = vgui.Create("DButton", fr)
    b:SetText("") b:SetPos(x, fr:GetTall() - 48) b:SetSize(200, 34)
    b.Paint = function(self, w, h)
      draw.RoundedBox(6, 0, 0, w, h, self:IsHovered() and Color(60, 66, 80) or COUL.carte)
      draw.SimpleText(txt, "MedicNormal", w / 2, h / 2, COUL.texte, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    b.DoClick = fn
  end
  bouton(L("db_copier"), 20, function() SetClipboardText(resume(d)) MEDIC.Notifier(L("db_copie"), COUL.bon) end)
  bouton(L("fermer"), fr:GetWide() - 220, function() fr:Remove() end)
  surface.PlaySound(d.score >= 50 and "buttons/button3.wav" or "buttons/button8.wav")
end

net.Receive("MEDIC_Debrief", function()
  local n = net.ReadUInt(16)
  local z = net.ReadData(n)
  local json = util.Decompress(z)
  local d = json and util.JSONToTable(json)
  if not d then return end
  MEDIC.DernierDebrief = d
  -- pas en plein geste : on attend la fin de l'action
  timer.Create("MEDIC_OuvrirDebrief", 0.5, 0, function()
    if MEDIC.Capture and MEDIC.Capture() then return end
    timer.Remove("MEDIC_OuvrirDebrief")
    ouvrir(d)
  end)
end)

concommand.Add("medic_dernier_debrief", function() if MEDIC.DernierDebrief then ouvrir(MEDIC.DernierDebrief) end end)
