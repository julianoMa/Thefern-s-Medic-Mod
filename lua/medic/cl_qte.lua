--[[---------------------------------------------------------------------------
  QTE (client). Le serveur envoie le début de l'action, répond à chaque
  épreuve et annonce la fin : tout passe par des messages fiables, le client
  ne peut plus rester bloqué.
  Pendant l'action, la vue est verrouillée, le soignant est accroupi et la
  souris déplace un viseur dans le cadre de l'épreuve.
  Clic droit : annuler l'action (ou arrêter un geste continu).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L

local VERT, ROUGE, BLANC, GRIS, BLEU = Color(70, 200, 110), Color(230, 70, 70), Color(240, 240, 240), Color(150, 155, 165), Color(80, 150, 255)
local FOND = Color(14, 16, 20, 230)
local CW, CH = 440, 250 -- cadre de l'épreuve

local A                -- action en cours { nom, types, pas, patient, zone, faites, etat, ... }
local E = {}           -- épreuve ouverte
local retour           -- dernier retour affiché { txt, c, t, fin }
MEDIC.QTEEtat = E

local function diff() return math.Clamp(C.QTEDifficulte or 1, 0.4, 3) end
function MEDIC.QTEActif() return A ~= nil end
function MEDIC.QTEAction() return A end

local function cadre()
  local x = ScrW() / 2 - CW / 2
  local y = ScrH() * 0.56
  return x, math.min(y, ScrH() - CH - 120), CW, CH
end

local function son(nom) surface.PlaySound(nom) end

---------------------------------------------------------------------------
-- Réseau
---------------------------------------------------------------------------
local function nouvelleEpreuve()
  for k in pairs(E) do E[k] = nil end
  local typ = A.types:sub(A.faites + 1, A.faites + 1)
  E.typ, E.t0 = typ, RealTime()
  local d = diff()
  MEDIC.RecentrerSouris(CW / 2 - 20, CH / 2 - 20)
  if typ == "c" then
    E.restant, E.vie = 3, 1.8 / d
  elseif typ == "j" then
    E.largeur = math.Clamp(0.17 / d, 0.06, 0.3)
    E.zone = math.Rand(0.12, 0.88 - E.largeur)
    E.vitesse = 0.7 * d
    E.phase = math.Rand(0, 1)
  elseif typ == "m" then
    E.zmin, E.zmax = 0.66, 0.86
    E.niveau, E.vitesse = 0, 0.55 * d
  elseif typ == "s" then
    E.requis, E.dedans, E.dehors = 2.2, 0, 0
    E.seed = math.Rand(0, 100)
    E.r = math.Clamp(46 / d, 24, 70)
  end
end

local function envoyer(reussi)
  if not A or A.etat ~= "ouverte" then return end
  A.etat = "envoyee"
  A.envoiT = RealTime()
  A.dernierEnvoi = reussi
  net.Start("MEDIC_QTE")
  net.WriteUInt(1, 2)
  net.WriteUInt(A.faites + 1, 4)
  net.WriteBool(reussi)
  net.SendToServer()
  if reussi then son("buttons/button14.wav") retour = { txt = L("qte_bien"), c = VERT, t = RealTime() }
  else son("buttons/button10.wav") retour = { txt = L("qte_rate_court"), c = ROUGE, t = RealTime() } end
end

net.Receive("MEDIC_QTE", function()
  local op = net.ReadUInt(3)
  if op == 1 then
    A = { nom = net.ReadString(), types = net.ReadString(), pas = net.ReadFloat(), patient = net.ReadEntity(), zone = net.ReadString(),
          faites = 0, etat = "attente" }
    A.ouvre = RealTime() + A.pas
    A.attenteDebut = RealTime()
    retour = nil
    if MEDIC.FermerRoue then MEDIC.FermerRoue() end
    if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
    son("items/medshot4.wav")
  elseif op == 2 then
    local faites, res, delai, restants = net.ReadUInt(4), net.ReadUInt(2), net.ReadFloat(), net.ReadUInt(4)
    if not A then return end
    A.faites = faites
    A.restants = restants
    A.etat = "attente"
    A.attenteDebut = RealTime()
    A.ouvre = RealTime() + math.max(0, delai)
    if res == 2 then retour = { txt = L("qte_rate", restants), c = ROUGE, t = RealTime() } end
  elseif op == 3 then
    local raison = net.ReadUInt(2)
    if A then
      if raison == 1 then retour = { txt = L("qte_fini", A.nom), c = VERT, t = RealTime(), fin = true } son("items/smallmedkit1.wav")
      elseif raison == 2 then retour = { txt = L("qte_echec", A.nom), c = ROUGE, t = RealTime(), fin = true }
      else retour = { txt = L("qte_annule"), c = GRIS, t = RealTime(), fin = true } end
    end
    A = nil
    for k in pairs(E) do E[k] = nil end
  end
end)

---------------------------------------------------------------------------
-- Clics
---------------------------------------------------------------------------
local function viseur()
  local x, y, w, h = cadre()
  local S = MEDIC.Saisie
  return x + w / 2 + S.x, y + h / 2 + S.y
end

function MEDIC.QTEClic(bouton, appui)
  if not A then return end
  if bouton == MOUSE_RIGHT then
    MEDIC.Action(MEDIC.ACT.STOP, IsValid(A.patient) and A.patient or LocalPlayer())
    son("buttons/combine_button7.wav")
    return
  end
  if A.etat ~= "ouverte" then return end
  if E.typ == "c" then
    if not appui or not E.cx then return end
    local vx, vy = viseur()
    if (vx - E.cx) ^ 2 + (vy - E.cy) ^ 2 <= 30 ^ 2 then
      E.restant = E.restant - 1
      son("buttons/lightswitch2.wav")
      if E.restant <= 0 then envoyer(true) else E.cx = nil end
    else
      envoyer(false)
    end
  elseif E.typ == "j" then
    if not appui then return end
    local v = E.pos or 0
    envoyer(v >= E.zone and v <= E.zone + E.largeur)
  elseif E.typ == "m" then
    if appui then E.tient = true
    elseif E.tient then
      E.tient = false
      envoyer(E.niveau >= E.zmin and E.niveau <= E.zmax)
    end
  end
end

---------------------------------------------------------------------------
-- Dessin
---------------------------------------------------------------------------
local function pingpong(x) x = x % 2 return x > 1 and 2 - x or x end

local function dessinerViseur(vx, vy, col)
  surface.SetDrawColor(col or BLANC)
  surface.DrawLine(vx - 10, vy, vx - 3, vy) surface.DrawLine(vx + 3, vy, vx + 10, vy)
  surface.DrawLine(vx, vy - 10, vx, vy - 3) surface.DrawLine(vx, vy + 3, vx, vy + 10)
  surface.DrawCircle(vx, vy, 6, 255, 255, 255, 200)
end

local function dessinerEpreuve(x, y, w, h, now, dt)
  local typ = E.typ
  local vx, vy = viseur()
  if typ == "c" then
    if not E.cx then
      E.cx = x + math.Rand(50, w - 50)
      E.cy = y + math.Rand(50, h - 50)
      E.ct = now
    end
    local age = (now - E.ct) / E.vie
    if age >= 1 then envoyer(false) return end
    local r = 26
    local anneau = r + (1 - age) * 50
    surface.DrawCircle(E.cx, E.cy, anneau, 255, 255, 255, 220)
    surface.DrawCircle(E.cx, E.cy, anneau - 1, 255, 255, 255, 140)
    local dedans = (vx - E.cx) ^ 2 + (vy - E.cy) ^ 2 <= 30 ^ 2
    MEDIC.Disque(E.cx, E.cy, r, dedans and Color(90, 230, 130, 240) or Color(60, 170, 100, 220))
    draw.SimpleText(tostring(E.restant), "MedicMoyen", E.cx, E.cy, BLANC, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    dessinerViseur(vx, vy)
  elseif typ == "j" or typ == "m" then
    local bx, by, bw, bh = x + 30, y + h / 2 - 20, w - 60, 40
    draw.RoundedBox(6, bx, by, bw, bh, Color(45, 49, 58))
    local zmin = typ == "j" and E.zone or E.zmin
    local zmax = typ == "j" and (E.zone + E.largeur) or E.zmax
    draw.RoundedBox(0, bx + bw * zmin, by, bw * (zmax - zmin), bh, Color(45, 160, 85))
    if typ == "j" then
      E.pos = pingpong((now - E.t0) * E.vitesse * 2 + E.phase)
      draw.RoundedBox(2, bx + bw * E.pos - 3, by - 10, 6, bh + 20, BLANC)
      if now - E.t0 > 8 / diff() then envoyer(false) end
    else
      if E.tient then
        E.niveau = E.niveau + dt * E.vitesse
        if E.niveau >= 1 then E.niveau = 1 E.tient = false envoyer(false) end
      elseif now - E.t0 > 8 then envoyer(false) end
      local dedans = E.niveau >= E.zmin and E.niveau <= E.zmax
      draw.RoundedBox(4, bx, by + 8, bw * E.niveau, bh - 16, dedans and VERT or BLEU)
    end
  elseif typ == "s" then
    local t = now - E.t0
    local d = diff()
    local cx = x + w / 2 + math.sin(t * 0.9 * d + E.seed) * (w / 2 - 70) * 0.85
    local cy = y + h / 2 + math.sin(t * 1.3 * d + E.seed * 2) * (h / 2 - 60) * 0.8
    local dedans = (vx - cx) ^ 2 + (vy - cy) ^ 2 <= E.r ^ 2
    if t > 0.6 then -- un temps pour attraper le cercle
      if dedans then E.dedans = E.dedans + dt else E.dehors = E.dehors + dt end
    end
    MEDIC.Disque(cx, cy, E.r, dedans and Color(60, 190, 110, 120) or Color(220, 70, 70, 90))
    surface.DrawCircle(cx, cy, E.r, 255, 255, 255, 200)
    local f = math.Clamp(E.dedans / E.requis, 0, 1)
    draw.RoundedBox(3, x + 30, y + h - 26, (w - 60) * f, 8, VERT)
    draw.RoundedBox(3, x + 30, y + h - 14, (w - 60) * math.Clamp(E.dehors / 1.6, 0, 1), 4, ROUGE)
    dessinerViseur(vx, vy, dedans and VERT or BLANC)
    if E.dedans >= E.requis then envoyer(true)
    elseif E.dehors >= 1.6 or t > 10 then envoyer(false) end
  end
end

local CONSIGNES = { c = "qte_c", j = "qte_j", m = "qte_m", s = "qte_s" }
local derniere = RealTime()

function MEDIC.DessinerQTE()
  local now = RealTime()
  local dt = math.min(now - derniere, 0.1)
  derniere = now
  local x, y, w, h = cadre()

  if A then
    if A.etat == "attente" and now >= A.ouvre then A.etat = "ouverte" nouvelleEpreuve() end
    -- relance si la réponse du serveur ne vient pas
    if A.etat == "envoyee" and now - A.envoiT > 4 then A.etat = "ouverte" end
    draw.RoundedBox(10, x - 10, y - 64, w + 20, h + 104, FOND)
    draw.SimpleText(A.nom, "MedicMoyen", x, y - 56, BLANC)
    for i = 1, #A.types do
      local col = i <= A.faites and VERT or (i == A.faites + 1 and BLEU or Color(70, 74, 82))
      draw.RoundedBox(4, x + w - #A.types * 26 + (i - 1) * 26, y - 48, 20, 10, col)
    end
    local consigne, couleur
    if retour and now - retour.t < 0.9 then
      consigne, couleur = retour.txt, retour.c
    elseif A.etat ~= "ouverte" then
      consigne, couleur = L("qte_prepare"), GRIS
      local f = math.Clamp((now - A.attenteDebut) / math.max(A.ouvre - A.attenteDebut, 0.01), 0, 1)
      draw.RoundedBox(4, x + 30, y + h / 2 - 4, (w - 60) * f, 8, BLEU)
    else
      consigne, couleur = L(CONSIGNES[E.typ] or "qte_c"), BLANC
    end
    draw.SimpleText(consigne, "MedicNormal", x, y - 26, couleur)
    surface.SetDrawColor(255, 255, 255, 20)
    surface.DrawOutlinedRect(x, y, w, h)
    if A.etat == "ouverte" then dessinerEpreuve(x, y, w, h, now, dt) end
    draw.SimpleText(L("qte_annuler_aide"), "MedicPetit", x + w / 2, y + h + 22, GRIS, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    return
  end

  -- message de fin (réussi, raté, annulé)
  if retour and retour.fin and now - retour.t < 2 then
    local a = math.Clamp((2 - (now - retour.t)) * 2, 0, 1)
    draw.SimpleTextOutlined(retour.txt, "MedicMoyen", ScrW() / 2, y + 20, ColorAlpha(retour.c, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200 * a))
  end
end

---------------------------------------------------------------------------
-- Rythme des gestes continus (MCE, BAVU, compression manuelle)
---------------------------------------------------------------------------
local R = { clics = {}, envoiT = 0, debut = 0, tx = "", maintien = {} }
MEDIC.QTERythmeEtat = R

function MEDIC.RythmeActif()
  return LocalPlayer():GetNWString("MedicContinu", "") ~= "" and C.QTE ~= false
end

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
  end
  local dernier = c[#c]
  if not dernier then return 0 end
  local depuis = now - dernier
  if depuis > regle.max + 2 then return math.Clamp(1 - (depuis - regle.max - 2) / 4, 0, 1) end
  local avant = c[#c - 1]
  if avant and dernier - avant < regle.min - 1 then return 0.5 end -- hyperventilation
  return 1
end

function MEDIC.RythmeClic(bouton, appui)
  if bouton == MOUSE_RIGHT then
    local p = LocalPlayer():GetNWEntity("MedicActPatient")
    MEDIC.Action(MEDIC.ACT.STOP, IsValid(p) and p or LocalPlayer())
    return
  end
  local typ = MEDIC.QTEContinus[R.tx]
  if not appui or not typ or typ == "h" then return end
  table.insert(R.clics, RealTime())
  son(typ == "r" and ("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav") or "player/breathe1.wav")
  R.pouls = RealTime()
end

hook.Add("Think", "MEDIC_QTERythme", function()
  local ply = LocalPlayer()
  if not IsValid(ply) then return end
  local tx = ply:GetNWString("MedicContinu", "")
  if tx ~= R.tx then
    R.tx, R.clics, R.maintien, R.debut = tx, {}, {}, RealTime()
    if tx ~= "" then
      if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
      if MEDIC.FermerRoue then MEDIC.FermerRoue() end
    end
  end
  local typ = MEDIC.QTEContinus[tx]
  if tx == "" or not typ or not C.QTE or not C.QTERythme then return end
  local now = RealTime()
  if typ == "h" then R.maintien[now] = input.IsMouseDown(MOUSE_LEFT) and not vgui.CursorVisible() end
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

local function dessinerRythme()
  local ply = LocalPlayer()
  local tx = ply:GetNWString("MedicContinu", "")
  if tx == "" then return end
  local typ = MEDIC.QTEContinus[tx]
  local now = RealTime()
  local w, h = 440, 116
  local x, y = ScrW() / 2 - w / 2, ScrH() * 0.66
  draw.RoundedBox(10, x, y, w, h, FOND)
  draw.SimpleText(MEDIC.NomTraitement(tx), "MedicMoyen", x + 14, y + 8, BLANC)
  draw.SimpleText(L("qte_arreter_aide"), "MedicPetit", x + w - 14, y + 14, GRIS, TEXT_ALIGN_RIGHT)
  if not (typ and C.QTE and C.QTERythme) then return end
  local q = R.qualite or 1
  draw.SimpleText(L("qte_rythme_" .. typ), "MedicNormal", x + 14, y + 42, GRIS)
  draw.RoundedBox(3, x + 14, y + 76, w - 28, 10, Color(45, 49, 58))
  local col = q >= 0.7 and VERT or (q >= 0.35 and Color(255, 200, 60) or ROUGE)
  draw.RoundedBox(3, x + 14, y + 76, (w - 28) * q, 10, col)
  draw.SimpleText(L("qte_qualite", math.Round(q * 100)), "MedicPetit", x + 14, y + 92, col)
  local regle = MEDIC.QTERythmes[typ]
  if typ == "r" then
    local periode = 60 / regle.cible
    local p = 1 - ((now % periode) / periode)
    MEDIC.Disque(x + w - 40, y + 56, 10 + p * 9, Color(80, 150, 255, 100 + p * 140))
    if #R.clics >= 2 then
      local dt = R.clics[#R.clics] - R.clics[#R.clics - 1]
      draw.SimpleText(math.Round(60 / math.max(dt, 0.1)) .. " /min", "MedicNormal", x + w - 70, y + 92, BLANC, TEXT_ALIGN_RIGHT)
    end
  elseif typ == "v" then
    local dernier = R.clics[#R.clics]
    local depuis = dernier and (now - dernier) or 99
    local txt = depuis < regle.min and L("qte_attendre", math.ceil(regle.min - depuis)) or L("qte_insuffler")
    draw.SimpleText(txt, "MedicNormal", x + w - 14, y + 92, depuis < regle.min and GRIS or VERT, TEXT_ALIGN_RIGHT)
  end
  if R.pouls and now - R.pouls < 0.12 then draw.RoundedBox(10, x, y, w, h, Color(255, 255, 255, 22)) end
end

hook.Add("HUDPaint", "MEDIC_QTE", function()
  if not IsValid(LocalPlayer()) then return end
  MEDIC.DessinerQTE()
  if not A then dessinerRythme() end
end)
