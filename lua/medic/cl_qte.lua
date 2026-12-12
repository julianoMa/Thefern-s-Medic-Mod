--[[---------------------------------------------------------------------------
  QTE (client) : les épreuves à la souris de chaque action, et le rythme des
  gestes continus (MCE, BAVU, compression manuelle).
  Le serveur ouvre chaque épreuve (MedicActPret) et valide le résultat.
  Les clics arrivent par MEDIC.QTEClic(x, y, appui) depuis le menu flottant.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local VERT, ROUGE, BLANC, GRIS = Color(70, 200, 110), Color(230, 70, 70), Color(240, 240, 240), Color(150, 155, 165)
local FOND = Color(18, 20, 24, 235)

local Q = {}          -- épreuve en cours
MEDIC.QTEEtat = Q
local annulerRect     -- bouton Annuler / Arrêter (x, y, w, h)

local function diff() return math.Clamp(C.QTEDifficulte or 1, 0.4, 3) end

local function envoyer(reussi)
  if Q.envoye then return end
  Q.envoye = true
  Q.resultat = reussi
  Q.resultatT = RealTime()
  net.Start("MEDIC_QTE")
  net.WriteUInt(1, 2)
  net.WriteBool(reussi)
  net.SendToServer()
  surface.PlaySound(reussi and "buttons/button14.wav" or "buttons/button10.wav")
end

local function ancre()
  if MEDIC.AncreFlottant then
    local x, y = MEDIC.AncreFlottant()
    if x then return x, y end
  end
  return ScrW() / 2, ScrH() / 2
end

-- Nouvelle épreuve
local function nouvelle(typ, cle)
  for k in pairs(Q) do Q[k] = nil end
  Q.typ, Q.cle, Q.t0 = typ, cle, RealTime()
  local d = diff()
  if typ == "c" then
    Q.restant = 3
    Q.vie = 1.6 / d
  elseif typ == "j" then
    Q.largeur = math.Clamp(0.17 / d, 0.06, 0.3)
    Q.zone = math.Rand(0.15, 0.85 - Q.largeur)
    Q.vitesse = 0.75 * d
    Q.phase = math.Rand(0, 1)
  elseif typ == "m" then
    Q.zmin, Q.zmax = 0.68, 0.86
    Q.niveau = 0
    Q.vitesse = 0.6 * d
  end
end

local function nouvelleCible()
  local ax, ay = ancre()
  Q.cx = ax + math.Rand(-150, 150)
  Q.cy = ay + math.Rand(-110, 110)
  Q.cx = math.Clamp(Q.cx, 60, ScrW() - 60)
  Q.cy = math.Clamp(Q.cy, 60, ScrH() - 60)
  Q.ct = RealTime()
end

local function pingpong(x) x = x % 2 return x > 1 and 2 - x or x end

-- Rectangle de la jauge (types j et m), sous le patient
local function rectJauge()
  local ax, ay = ancre()
  local w = 360
  return math.Clamp(ax - w / 2, 10, ScrW() - w - 10), math.Clamp(ay + 150, 80, ScrH() - 120), w, 34
end

---------------------------------------------------------------------------
-- Rythme des gestes continus
---------------------------------------------------------------------------
local R = { clics = {}, envoiT = 0, debut = 0, tx = "", maintien = {} }
MEDIC.QTERythmeEtat = R

local function qualiteRythme(typ, now)
  if typ == "h" then
    local n, ok = 0, 0
    for t, v in pairs(R.maintien) do
      if now - t > 3 then R.maintien[t] = nil else n = n + 1 if v then ok = ok + 1 end end
    end
    return n > 0 and ok / n or 0
  end
  local regle = MEDIC.QTERythmes[typ]
  local c = R.clics
  while #c > 0 and now - c[1] > (typ == "v" and 20 or 4) do table.remove(c, 1) end
  if typ == "r" then
    local bons = 0
    for i = 2, #c do
      local dt = c[i] - c[i - 1]
      if dt >= regle.min - 0.06 and dt <= regle.max + 0.08 then bons = bons + 1 end
    end
    return math.Clamp(bons / 6, 0, 1)
  else
    local dernier = c[#c]
    if not dernier then return 0 end
    local depuis = now - dernier
    if depuis > regle.max + 2 then return math.Clamp(1 - (depuis - regle.max - 2) / 4, 0, 1) end
    local avant = c[#c - 1]
    if avant and dernier - avant < regle.min - 1 then return 0.5 end -- hyperventilation
    return 1
  end
end

hook.Add("Think", "MEDIC_QTERythme", function()
  local ply = LocalPlayer()
  if not IsValid(ply) then return end
  local tx = ply:GetNWString("MedicContinu", "")
  if tx ~= R.tx then
    R.tx, R.clics, R.maintien, R.debut = tx, {}, {}, RealTime()
  end
  local typ = MEDIC.QTEContinus[tx]
  if tx == "" or not typ or not C.QTE or not C.QTERythme then return end
  local now = RealTime()
  if typ == "h" then
    local bas = MEDIC.FlotActif and MEDIC.FlotActif() and input.IsMouseDown(MOUSE_LEFT) and not MEDIC.SourisSurMenu
    R.maintien[now] = bas and true or false
  end
  if now - R.envoiT >= 1 then
    R.envoiT = now
    local q = (now - R.debut < 3) and 1 or qualiteRythme(typ, now)
    R.qualite = q
    net.Start("MEDIC_QTE")
    net.WriteUInt(2, 2)
    net.WriteUInt(math.Round(q * 100), 7)
    net.SendToServer()
  end
end)

---------------------------------------------------------------------------
-- Clics (appelé par le menu flottant). Renvoie true si le clic est consommé.
---------------------------------------------------------------------------
function MEDIC.QTEClic(x, y, appui)
  local ply = LocalPlayer()
  if appui and annulerRect then
    local r = annulerRect
    if x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] then
      local p = ply:GetNWEntity("MedicActPatient")
      MEDIC.Action(MEDIC.ACT.STOP, IsValid(p) and p or ply)
      surface.PlaySound("buttons/combine_button7.wav")
      return true
    end
  end
  if Q.typ and not Q.envoye and Q.ouverte then
    if Q.typ == "c" then
      if not appui then return true end
      if (x - Q.cx) ^ 2 + (y - Q.cy) ^ 2 <= 26 ^ 2 then
        Q.restant = Q.restant - 1
        surface.PlaySound("buttons/lightswitch2.wav")
        if Q.restant <= 0 then envoyer(true) else nouvelleCible() end
      else
        envoyer(false)
      end
    elseif Q.typ == "j" then
      if not appui then return true end
      local v = pingpong((RealTime() - Q.t0) * Q.vitesse * 2 + Q.phase)
      envoyer(v >= Q.zone and v <= Q.zone + Q.largeur)
    elseif Q.typ == "m" then
      if appui then Q.tient = true
      elseif Q.tient then
        Q.tient = false
        envoyer(Q.niveau >= Q.zmin and Q.niveau <= Q.zmax)
      end
    end
    return true
  end
  return false
end

-- Clic libre (hors menu) pendant un geste continu : compte pour le rythme
function MEDIC.RythmeClic(appui)
  local typ = MEDIC.QTEContinus[R.tx]
  if not appui or not typ or typ == "h" then return false end
  table.insert(R.clics, RealTime())
  surface.PlaySound(typ == "r" and "physics/body/body_medium_impact_soft1.wav" or "player/breathe1.wav")
  R.pouls = RealTime()
  return true
end

---------------------------------------------------------------------------
-- Dessin
---------------------------------------------------------------------------
local function carte(x, y, w, h)
  draw.RoundedBox(8, x, y, w, h, FOND)
end

local function boutonRouge(x, y, w, h, txt)
  local mx, my = gui.MousePos()
  local survol = mx >= x and mx <= x + w and my >= y and my <= y + h
  draw.RoundedBox(6, x, y, w, h, survol and Color(190, 60, 60) or Color(140, 45, 45))
  draw.SimpleText(txt, "MedicNormal", x + w / 2, y + h / 2, BLANC, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
  annulerRect = { x, y, w, h }
end

local function dessinerEpreuve(now)
  if Q.typ == "c" then
    if not Q.cx then nouvelleCible() end
    local age = (now - Q.ct) / Q.vie
    if age >= 1 then envoyer(false) return end
    local r = 22
    local anneau = r + (1 - age) * 46
    surface.DrawCircle(Q.cx, Q.cy, anneau, 255, 255, 255, 200)
    surface.DrawCircle(Q.cx, Q.cy, anneau - 1, 255, 255, 255, 120)
    draw.RoundedBox(r, Q.cx - r, Q.cy - r, r * 2, r * 2, Color(70, 200, 110, 230))
    draw.SimpleText(tostring(Q.restant), "MedicMoyen", Q.cx, Q.cy, BLANC, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
  elseif Q.typ == "j" or Q.typ == "m" then
    local x, y, w, h = rectJauge()
    draw.RoundedBox(6, x - 4, y - 4, w + 8, h + 8, FOND)
    draw.RoundedBox(4, x, y, w, h, Color(50, 54, 62))
    local zmin = Q.typ == "j" and Q.zone or Q.zmin
    local zmax = Q.typ == "j" and (Q.zone + Q.largeur) or Q.zmax
    draw.RoundedBox(0, x + w * zmin, y, w * (zmax - zmin), h, Color(50, 170, 90))
    if Q.typ == "j" then
      local v = pingpong((now - Q.t0) * Q.vitesse * 2 + Q.phase)
      draw.RoundedBox(2, x + w * v - 3, y - 8, 6, h + 16, BLANC)
      if now - Q.t0 > 7 / diff() then envoyer(false) end
    else
      if Q.tient then
        Q.niveau = Q.niveau + FrameTime() * Q.vitesse
        if Q.niveau >= 1 then Q.niveau = 1 Q.tient = false envoyer(false) end
      elseif now - Q.t0 > 7 then envoyer(false) end
      local col = (Q.niveau >= Q.zmin and Q.niveau <= Q.zmax) and VERT or Color(80, 150, 255)
      draw.RoundedBox(4, x, y + 6, w * Q.niveau, h - 12, col)
    end
  end
end

local CONSIGNES = { c = "qte_c", j = "qte_j", m = "qte_m" }

function MEDIC.DessinerQTE()
  annulerRect = nil
  local ply = LocalPlayer()
  if not IsValid(ply) or IsValid(MEDIC.Menu) then return end
  local now = RealTime()
  local cnow = CurTime()
  local types = ply:GetNWString("MedicActTypes", "")
  local occupe = ply:GetNWFloat("MedicActFin", 0) > cnow
  local ax, ay = ancre()

  if occupe and types ~= "" then
    local faites = ply:GetNWInt("MedicActFaites", 0)
    local pret = ply:GetNWFloat("MedicActPret", 0)
    local cle = faites .. ":" .. pret
    local typ = types:sub(faites + 1, faites + 1)
    if Q.cle ~= cle and typ ~= "" then nouvelle(typ, cle) Q.attenteT = cnow end
    Q.ouverte = cnow >= pret

    -- carte de l'action : nom, étapes, consigne, Annuler
    local w, h = 380, 96
    local x, y = math.Clamp(ax - w / 2, 10, ScrW() - w - 10), math.Clamp(ay - 230, 10, ScrH() - h - 10)
    carte(x, y, w, h)
    draw.SimpleText(ply:GetNWString("MedicActNom", ""), "MedicMoyen", x + 12, y + 8, BLANC)
    for i = 1, #types do
      local col = i <= faites and VERT or (i == faites + 1 and Color(80, 150, 255) or Color(70, 74, 82))
      draw.RoundedBox(4, x + 12 + (i - 1) * 26, y + 40, 20, 8, col)
    end
    local consigne
    if Q.envoye and Q.resultat == false and now - Q.resultatT < 1.2 then
      consigne, Q.couleur = L("qte_rate_court"), ROUGE
    elseif not Q.ouverte then
      local f = math.Clamp((cnow - (Q.attenteT or cnow)) / math.max(pret - (Q.attenteT or cnow), 0.01), 0, 1)
      draw.RoundedBox(3, x + 12, y + 56, (w - 130) * f, 6, Color(80, 150, 255))
      consigne, Q.couleur = L("qte_prepare"), GRIS
    else
      consigne, Q.couleur = L(CONSIGNES[Q.typ] or "qte_c"), BLANC
    end
    draw.SimpleText(consigne, "MedicNormal", x + 12, y + 68, Q.couleur or BLANC)
    boutonRouge(x + w - 110, y + 52, 98, 34, L("annuler"))
    if Q.ouverte and not Q.envoye then dessinerEpreuve(now) end
    return
  end
  if Q.typ then for k in pairs(Q) do Q[k] = nil end end

  -- geste continu : rythme
  local tx = ply:GetNWString("MedicContinu", "")
  local typ = MEDIC.QTEContinus[tx]
  if tx ~= "" then
    local w, h = 380, 104
    local x, y = math.Clamp(ax - w / 2, 10, ScrW() - w - 10), math.Clamp(ay - 230, 10, ScrH() - h - 10)
    carte(x, y, w, h)
    draw.SimpleText(MEDIC.NomTraitement(tx), "MedicMoyen", x + 12, y + 8, BLANC)
    boutonRouge(x + w - 110, y + 8, 98, 32, L("arreter"))
    if typ and C.QTE and C.QTERythme then
      local q = R.qualite or 1
      draw.SimpleText(L("qte_rythme_" .. typ), "MedicNormal", x + 12, y + 44, GRIS)
      draw.RoundedBox(3, x + 12, y + 72, w - 24, 10, Color(50, 54, 62))
      local col = q >= 0.7 and VERT or (q >= 0.35 and Color(255, 200, 60) or ROUGE)
      draw.RoundedBox(3, x + 12, y + 72, (w - 24) * q, 10, col)
      draw.SimpleText(L("qte_qualite", math.Round(q * 100)), "MedicPetit", x + 12, y + 84, col)
      -- métronome / repère
      local regle = MEDIC.QTERythmes[typ]
      if typ == "r" then
        local periode = 60 / regle.cible
        local p = 1 - ((now % periode) / periode)
        local r = 10 + p * 8
        draw.RoundedBox(r, x + w - 60 - r, y + 84 - r, r * 2, r * 2, Color(80, 150, 255, 120 + p * 120))
        if #R.clics >= 2 then
          local dt = R.clics[#R.clics] - R.clics[#R.clics - 1]
          draw.SimpleText(math.Round(60 / math.max(dt, 0.1)) .. " /min", "MedicPetit", x + w - 140, y + 84, GRIS)
        end
      elseif typ == "v" then
        local dernier = R.clics[#R.clics]
        local depuis = dernier and (now - dernier) or 99
        local txt = depuis < regle.min and L("qte_attendre", math.ceil(regle.min - depuis)) or L("qte_insuffler")
        draw.SimpleText(txt, "MedicNormal", x + w - 130, y + 44, depuis < regle.min and GRIS or VERT)
      end
      if R.pouls and now - R.pouls < 0.15 then
        draw.RoundedBox(8, x, y, w, h, Color(255, 255, 255, 25))
      end
    end
  end
end

-- Dessiné par le menu flottant (au-dessus de lui) quand il est ouvert
hook.Add("HUDPaint", "MEDIC_QTE", function() if not MEDIC.Flot then MEDIC.DessinerQTE() end end)
