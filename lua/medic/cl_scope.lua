--[[---------------------------------------------------------------------------
  Scope (moniteur multiparamétrique) et défibrillateur, côté client.
  Le serveur n'envoie que les valeurs (1/s) ; les courbes sont synthétisées
  ici : ECG (dérivation II) battement par battement selon le rythme et la FC,
  pléthysmographie liée au débit, capnographie liée à la FR et à l'EtCO2.
  Balayage "à l'ancienne" : le tracé s'écrit de gauche à droite et efface.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local exp, sin, pi = math.exp, math.sin, math.pi
local function g(t, mu, s) local d = (t - mu) / s return exp(-0.5 * d * d) end

---------------------------------------------------------------------------
-- Gabarits de complexes (t en secondes depuis le début du battement)
---------------------------------------------------------------------------
local Gabarits = {
  normal = function(t, k)
    return 0.15 * g(t, 0.08 * k, 0.025) - 0.10 * g(t, 0.165 * k, 0.008) + 1.25 * g(t, 0.185 * k, 0.010)
      - 0.28 * g(t, 0.205 * k, 0.010) + 0.30 * g(t, 0.40 * k, 0.05 * k)
  end,
  sansP = function(t, k)
    return -0.10 * g(t, 0.165 * k, 0.008) + 1.2 * g(t, 0.185 * k, 0.010) - 0.28 * g(t, 0.205 * k, 0.010) + 0.28 * g(t, 0.40 * k, 0.05 * k)
  end,
  large = function(t, k)
    return 1.0 * g(t, 0.10, 0.04) - 0.55 * g(t, 0.21, 0.05) - 0.35 * g(t, 0.40, 0.07)
  end,
  tv = function(t, k)
    return 1.1 * g(t, 0.08 * k, 0.05 * k) - 0.9 * g(t, 0.22 * k, 0.06 * k)
  end,
  hyperk = function(t, k)
    return 0.05 * g(t, 0.07, 0.03) + 0.9 * g(t, 0.2, 0.022) - 0.45 * g(t, 0.25, 0.025) + 0.85 * g(t, 0.42, 0.035)
  end,
  aesp = function(t, k)
    return 0.08 * g(t, 0.08, 0.03) + 0.7 * g(t, 0.2, 0.025) - 0.3 * g(t, 0.25, 0.03) + 0.15 * g(t, 0.45, 0.07)
  end,
  p = function(t) return 0.15 * g(t, 0.05, 0.025) end,
}

---------------------------------------------------------------------------
-- Générateur ECG par patient
---------------------------------------------------------------------------
local Gen = {}
Gen.__index = Gen

function MEDIC.NouveauGenerateur()
  return setmetatable({ beats = {}, prochain = 0, pProchain = 0, n = 0, t = 0 }, Gen)
end

-- Programme les battements jusqu'à t ; renvoie true si un QRS est né (bip)
function Gen:Programmer(t, S)
  local r = S.rythme or "RS"
  local fc = math.max(S.fc or 0, 1)
  local bip = false
  if r == "FV" or r == "ASYSTOLIE" then self.prochain = t + 0.2 return false end
  if r == "BAV3" then
    -- ondes P indépendantes
    while self.pProchain <= t do
      table.insert(self.beats, { t0 = self.pProchain, type = "p", k = 1 })
      self.pProchain = self.pProchain + 60 / 80
    end
  end
  while self.prochain <= t do
    self.n = self.n + 1
    local rr = 60 / fc
    local typ, k = "normal", math.Clamp(rr / 0.8, 0.55, 1.2)
    if r == "FA" then typ = "sansP" rr = rr * math.Rand(0.6, 1.4)
    elseif r == "TV" or r == "TVSP" then typ = "tv"
    elseif r == "HYPERK" then typ = "hyperk"
    elseif r == "AESP" then typ = "aesp"
    elseif r == "BAV3" then typ = "large"
    elseif r == "ESV" and self.n % 6 == 0 then typ = "large" rr = rr * 1.6
    end
    table.insert(self.beats, { t0 = self.prochain, type = typ, k = k, pouls = MEDIC.Rythmes[r] and MEDIC.Rythmes[r].pouls })
    self.prochain = self.prochain + rr
    bip = true
  end
  -- purge
  while #self.beats > 0 and t - self.beats[1].t0 > 1.5 do table.remove(self.beats, 1) end
  return bip
end

function Gen:ECG(t, S)
  local r = S.rythme or "RS"
  local v = 0
  if r == "FV" then
    local a = 0.5 + 0.25 * sin(t * 0.7)
    v = a * (0.6 * sin(2 * pi * 4.6 * t) + 0.35 * sin(2 * pi * 6.3 * t + 1.3) + 0.25 * sin(2 * pi * 2.9 * t + 0.4))
  elseif r == "ASYSTOLIE" then
    v = 0.03 * sin(t * 0.9)
  else
    for _, b in ipairs(self.beats) do
      local dt = t - b.t0
      if dt >= 0 and dt < 1.2 then v = v + (Gabarits[b.type] or Gabarits.normal)(dt, b.k) end
    end
    if r == "FA" then v = v + 0.06 * sin(2 * pi * 6.5 * t) + 0.04 * sin(2 * pi * 9.1 * t + 1) end
  end
  if S.mce then v = v + 0.9 * sin(2 * pi * 1.85 * t) ^ 3 end
  return v + math.Rand(-0.015, 0.015)
end

function Gen:Pleth(t, S)
  local v = 0
  local perf = S.perf or 1
  if S.spo2 then
    for _, b in ipairs(self.beats) do
      if b.pouls ~= false then
        local dt = t - b.t0 - 0.22
        if dt >= 0 then v = v + perf * (g(dt, 0.18, 0.07) + 0.35 * g(dt, 0.42, 0.07)) end
      end
    end
  elseif S.mce then
    v = 0.15 * math.max(0, sin(2 * pi * 1.85 * t))
  end
  return v
end

function Gen:CO2(t, S)
  local et = S.etco2 or 0
  local fr = S.fr or 0
  if S.mce and not S.ventile then return 0 end
  if fr <= 0 or et <= 0 then return 0 end
  local cycle = 60 / fr
  local ph = (t % cycle) / cycle
  -- expiration sur 45 % du cycle : montée rapide, plateau, chute
  local v
  if ph < 0.05 then v = ph / 0.05
  elseif ph < 0.45 then v = 1 + (ph - 0.05) * 0.15
  elseif ph < 0.5 then v = (0.5 - ph) / 0.05
  else v = 0 end
  return v * et / 50
end

---------------------------------------------------------------------------
-- Balayage d'une courbe
---------------------------------------------------------------------------
local Trace = {}
Trace.__index = Trace
local function nouvelleTrace() return setmetatable({ buf = {}, x = 0, w = 0 }, Trace) end

function Trace:Avancer(w, nPx, f, t0, dtPx)
  if self.w ~= w then self.buf = {} self.x = 0 self.w = w end
  for i = 1, nPx do
    self.x = self.x + 1
    if self.x > w then self.x = 1 end
    self.buf[self.x] = f(t0 + i * dtPx)
  end
end

function Trace:Dessiner(x, y, w, h, col, echelle, centre)
  surface.SetDrawColor(col)
  local prev
  for i = 1, w do
    local v = self.buf[i]
    if v and i ~= self.x + 1 and i ~= self.x + 2 and i ~= self.x + 3 then
      local py = y + h * centre - v * echelle * h
      py = math.Clamp(py, y, y + h)
      if prev then
        surface.DrawLine(x + i - 1, prev, x + i, py)
        surface.DrawLine(x + i - 1, prev + 1, x + i, py + 1)
      end
      prev = py
    else
      prev = nil
    end
  end
end

---------------------------------------------------------------------------
-- Sons
---------------------------------------------------------------------------
local function son(f, pitch, vol)
  if not C.AlarmesSonores and f ~= "bip" then return end
  local p = LocalPlayer()
  sound.Play("medic/" .. f .. ".wav", p:EyePos(), 60, pitch or 100, vol or 0.6)
end

---------------------------------------------------------------------------
-- Alarmes
---------------------------------------------------------------------------
local function alarmes(S, fiche)
  local A = C.Alarmes
  local out = {}
  local hautes = false
  if S.elec or S.scope then
    if S.rythme == "ASYSTOLIE" then out[#out + 1] = L("al_asystolie") hautes = true
    elseif S.rythme == "FV" then out[#out + 1] = L("al_fv") hautes = true
    elseif S.rythme == "TVSP" or S.rythme == "TV" then out[#out + 1] = L("al_tv") hautes = true
    elseif S.fc < A.fc_bas then out[#out + 1] = L("al_fc_basse") hautes = true
    elseif S.fc > A.fc_haut then out[#out + 1] = L("al_fc_haute") end
  end
  if S.scope then
    if not S.spo2 then out[#out + 1] = L("al_spo2_signal")
    elseif S.spo2 < A.spo2_bas then out[#out + 1] = L("al_spo2_basse") if S.spo2 < 85 then hautes = true end end
    if S.fr < A.fr_bas then out[#out + 1] = L("al_apnee") hautes = true elseif S.fr > A.fr_haut then out[#out + 1] = L("al_fr_haute") end
    local pni = fiche and fiche.pni
    if pni and pni.tas then
      if pni.tas < A.tas_bas then out[#out + 1] = L("al_tas_basse") elseif pni.tas > A.tas_haut then out[#out + 1] = L("al_tas_haute") end
    end
  end
  if S.capno and S.etco2 < A.etco2_bas then out[#out + 1] = L("al_etco2") end
  return out, hautes
end

---------------------------------------------------------------------------
-- Panneau scope
---------------------------------------------------------------------------
local COL = {
  fond = Color(6, 8, 10), grille = Color(20, 30, 28), ecg = Color(60, 255, 90), pleth = Color(60, 220, 255),
  co2 = Color(255, 230, 60), pni = Color(255, 120, 120), blanc = Color(235, 235, 235), gris = Color(110, 110, 110),
  alarme = Color(255, 40, 40), jaune = Color(255, 210, 0),
}

function MEDIC.CreerScope(parent, patient)
  local pnl = vgui.Create("DPanel", parent)
  local gen = MEDIC.NouveauGenerateur()
  local tEcg, tPl, tCo = nouvelleTrace(), nouvelleTrace(), nouvelleTrace()
  local tSim = 0
  local dernier = RealTime()
  local flash = 0
  local alarmeT = 0
  local accPx = 0
  pnl.Paint = function(self, w, h)
    local S = MEDIC.Scope[patient]
    local fiche = MEDIC.Fiche
    surface.SetDrawColor(COL.fond) surface.DrawRect(0, 0, w, h)
    if not S or CurTime() - (S.recu or 0) > 3 then
      draw.SimpleText(L("scope_pas_connecte"), "MedicMoyen", w / 2, h / 2, COL.gris, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
      return
    end
    local now = RealTime()
    local dt = math.min(now - dernier, 0.2)
    dernier = now
    local wTr = math.floor(w * 0.68)
    local pxParS = wTr / 6
    -- accumulateur de pixels : à haut FPS, un frame fait moins d'un pixel ; sans lui le tracé n'avançait plus
    accPx = math.min(accPx + dt * pxParS, wTr)
    local nPx = math.floor(accPx)
    accPx = accPx - nPx
    local dtPx = 1 / pxParS
    local t0 = tSim
    tSim = tSim + nPx * dtPx
    if gen.prochain == 0 then gen.prochain = tSim end
    if (S.elec or S.scope) and gen:Programmer(tSim + 0.3, S) then
      -- le bip est joué à la naissance du QRS (légère avance pour le tampon)
    end
    -- bips QRS : détection sur le tampon
    for _, b in ipairs(gen.beats) do
      if not b.bip and b.t0 + 0.185 <= tSim and b.type ~= "p" then
        b.bip = true
        flash = now
        if S.scope and b.pouls ~= false then
          son("bip", S.spo2 and math.Clamp(60 + S.spo2 * 0.5, 80, 115) or 90, 0.35)
        end
      end
    end
    -- grille
    surface.SetDrawColor(COL.grille)
    for gx = 0, wTr, 25 do surface.DrawLine(gx, 0, gx, h) end
    local hTr = h / 3
    if S.elec or S.scope then
      tEcg:Avancer(wTr, nPx, function(t) return gen:ECG(t, S) end, t0, dtPx)
      tEcg:Dessiner(0, 0, wTr, hTr, COL.ecg, 0.32, 0.62)
      draw.SimpleText("II  x1", "MedicPetit", 6, 4, COL.ecg)
    else
      draw.SimpleText(L("scope_derivation_off"), "MedicPetit", 6, 4, COL.gris)
    end
    if S.scope then
      tPl:Avancer(wTr, nPx, function(t) return gen:Pleth(t, S) end, t0, dtPx)
      tPl:Dessiner(0, hTr, wTr, hTr, COL.pleth, 0.55, 0.85)
      draw.SimpleText("Pleth", "MedicPetit", 6, hTr + 4, COL.pleth)
    end
    if S.capno then
      tCo:Avancer(wTr, nPx, function(t) return gen:CO2(t, S) end, t0, dtPx)
      tCo:Dessiner(0, hTr * 2, wTr, hTr, COL.co2, 0.8, 0.92)
      draw.SimpleText("CO2", "MedicPetit", 6, hTr * 2 + 4, COL.co2)
    end
    -- colonne numérique
    local x = wTr + 8
    local cw = w - x - 6
    local function bloc(y, hh, titre, val, col, sous)
      surface.SetDrawColor(30, 30, 30) surface.DrawOutlinedRect(x, y, cw, hh)
      draw.SimpleText(titre, "MedicPetit", x + 4, y + 2, col)
      draw.SimpleText(val, "MedicGrand", x + cw - 6, y + hh / 2 + 4, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
      if sous then draw.SimpleText(sous, "MedicPetit", x + 4, y + hh - 18, col) end
    end
    local bh = math.floor((h - 10) / 5)
    local fcTxt = "---"
    if (S.elec or S.scope) and S.rythme ~= "FV" and S.rythme ~= "ASYSTOLIE" then
      fcTxt = tostring(S.mce and math.random(100, 120) or S.fc)
    elseif S.rythme == "ASYSTOLIE" and (S.elec or S.scope) then fcTxt = "0" end
    bloc(2, bh, L("sc_fc") .. ((now - flash < 0.15) and "  ♥" or ""), fcTxt, COL.ecg)
    bloc(2 + bh, bh, "SpO2 %", S.scope and (S.spo2 and tostring(S.spo2) or "?") or "", COL.pleth)
    local pni = fiche and fiche.pni
    local pniTxt, pniSous = "", nil
    if S.scope then
      if fiche and fiche.pni_cours then pniTxt = "..." pniSous = L("sc_pni_cours")
      elseif pni and pni.err then pniTxt = "?" pniSous = pni.h .. "  " .. L("sc_pni_err")
      elseif pni then pniTxt = pni.tas .. "/" .. pni.tad pniSous = "(" .. pni.tam .. ")  " .. pni.h
      else pniTxt = "-/-" end
      if fiche and fiche.pni_auto then pniSous = (pniSous or "") .. "  AUTO" end
    end
    bloc(2 + bh * 2, bh, L("sc_pni"), pniTxt, COL.pni, pniSous)
    bloc(2 + bh * 3, bh, L("sc_fr"), S.scope and tostring(S.fr) or "", COL.blanc)
    local bas = S.capno and tostring(S.etco2) or ""
    bloc(2 + bh * 4, bh, "EtCO2  /  T°", bas .. (S.temp and ("  " .. string.format("%.1f", S.t)) or ""), COL.co2)
    -- alarmes
    local al, hautes = alarmes(S, fiche)
    if #al > 0 then
      local clign = math.floor(now * 2) % 2 == 0
      local txt = table.concat(al, "  ")
      surface.SetFont("MedicMoyen")
      local tw = surface.GetTextSize(txt)
      if clign or not hautes then
        surface.SetDrawColor(hautes and COL.alarme or COL.jaune)
        surface.DrawRect(wTr - tw - 16, 2, tw + 12, 26)
        draw.SimpleText(txt, "MedicMoyen", wTr - 10, 3, Color(0, 0, 0), TEXT_ALIGN_RIGHT)
      end
      if now > alarmeT and C.AlarmesSonores then
        alarmeT = now + (hautes and 1.2 or 4)
        son(hautes and "alarme_haute" or "alarme_moyenne", 100, 0.5)
      end
    end
    if S.mce then draw.SimpleText(L("sc_rcp"), "MedicMoyen", 8, h - 28, COL.jaune) end
  end
  return pnl
end

---------------------------------------------------------------------------
-- Défibrillateur
---------------------------------------------------------------------------
function MEDIC.CreerDefib(parent, patient)
  local pnl = vgui.Create("DPanel", parent)
  local energies = { 50, 100, 150, 200, 300, 360 }
  local choix = 4
  local function cmd(c, v)
    MEDIC.Action(MEDIC.ACT.DEFIB, patient, function() net.WriteUInt(c, 3) net.WriteUInt(v or 0, 9) end)
  end
  pnl.Paint = function(self, w, h)
    surface.SetDrawColor(25, 25, 25) surface.DrawRect(0, 0, w, h)
    local F = MEDIC.Fiche and MEDIC.Fiche.defib
    if not F then return end
    local elec = false
    for _, d in ipairs(MEDIC.Fiche.disp or {}) do if d.tx == "electrodes_defib" then elec = true end end
    draw.SimpleText(L("defib_titre") .. "  [" .. (F.mode == "dae" and "DAE" or L("defib_manuel")) .. "]", "MedicMoyen", 8, 4, Color(255, 200, 0))
    if not elec then draw.SimpleText(L("defib_pas_electrodes"), "MedicNormal", 8, 34, Color(200, 200, 200)) return end
    local msg = F.msg and L(F.msg) or ""
    if F.enc then msg = L("defib_charge") end
    draw.SimpleText(msg, "MedicNormal", 8, 34, (F.ch or 0) > 0 and Color(255, 80, 80) or color_white)
    draw.SimpleText(L("defib_energie", F.mode == "dae" and 150 or energies[choix], F.ch or 0), "MedicNormal", 8, 58, color_white)
    if F.sync then draw.SimpleText("SYNC", "MedicMoyen", w - 70, 4, Color(80, 255, 80)) end
  end
  local function bouton(txt, x, y, ww, fn, couleur)
    local b = vgui.Create("DButton", pnl)
    b:SetText(txt) b:SetPos(x, y) b:SetSize(ww, 30) b:SetFont("MedicNormal")
    b.DoClick = fn
    if couleur then b:SetTextColor(couleur) end
    return b
  end
  local y = 86
  bouton(L("defib_analyser"), 8, y, 110, function() cmd(1) end)
  local bMoins = bouton("-", 124, y, 30, function() choix = math.max(1, choix - 1) end)
  local bPlus = bouton("+", 158, y, 30, function() choix = math.min(#energies, choix + 1) end)
  local bCharger = bouton(L("defib_charger"), 194, y, 100, function() cmd(2, energies[choix]) end)
  local bChoc = bouton("⚡ " .. L("defib_choc"), 300, y, 110, function() cmd(3) surface.PlaySound("medic/choc.wav") end, Color(200, 0, 0))
  local bDes = bouton(L("defib_desarmer"), 416, y, 100, function() cmd(4) end)
  local bMode = bouton(L("defib_mode"), 8, y + 36, 110, function() cmd(5) end)
  local bSync = bouton("Sync", 124, y + 36, 64, function() cmd(6) end)
  pnl.Think = function()
    local F = MEDIC.Fiche and MEDIC.Fiche.defib
    local manuel = F and F.mode == "manuel"
    bMoins:SetVisible(manuel) bPlus:SetVisible(manuel) bCharger:SetVisible(manuel) bSync:SetVisible(manuel)
    bChoc:SetEnabled(F and (F.ch or 0) > 0)
    local caps = MEDIC.CapacitesLocales and MEDIC.CapacitesLocales() or {}
    bMode:SetVisible((caps["*"] and C.DefibSac ~= "dae") or caps.defib_manuel)
    -- son de charge
    if F and F.enc and not pnl.sonCharge then pnl.sonCharge = true surface.PlaySound("medic/charge.wav") end
    if F and not F.enc then pnl.sonCharge = nil end
  end
  return pnl
end
