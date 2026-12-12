--[[---------------------------------------------------------------------------
  Ce qui se voit sur le patient, pour tous les joueurs :
  - le matériel posé (garrot, pansements, minerve, attelles, ceinture pelvienne,
    masque O2 et bouteille, BAVU, sonde d'intubation, VVP / IO et perfusion,
    électrodes, défibrillateur, scope posé au sol avec son écran animé...)
  - le sang qui coule des plaies qui saignent
  - le scope bipe au rythme du cœur (hauteur selon la SpO2) et sonne en alarme
  - le soignant s'accroupit et fait les gestes (massage, insufflations)
  Tout est construit à partir de formes simples du jeu de base : aucun
  contenu à télécharger. Les données viennent de MedicProps / MedicVit.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config

local DISTANCE = 1400
local CUBE, TUBE_R, TUBE_H, SPHERE = 11.86, 23.7, 47.45, 11.86
local M_BOITE = "models/hunter/blocks/cube025x025x025.mdl"
local M_TUBE = "models/hunter/tubes/tube1x1x1.mdl"
local M_SPHERE = "models/hunter/misc/sphere025x025.mdl"
local MAT_BLANC = Material("models/debug/debugwhite")
local MAT_CABLE = Material("cable/cable2")

local COL = {
  noir = Color(25, 25, 25), blanc = Color(235, 235, 230), beige = Color(225, 210, 175), orange = Color(235, 120, 30),
  bleu = Color(40, 90, 200), vert = Color(60, 170, 90), vertO2 = Color(120, 220, 150, 150), gris = Color(80, 84, 90),
  grisClair = Color(160, 165, 170), jaune = Color(240, 200, 40), or_ = Color(215, 175, 60), rouge = Color(200, 40, 40),
  bleuBAVU = Color(70, 130, 230, 210), clair = Color(210, 230, 255, 140), ecran = Color(5, 8, 10), defib = Color(210, 200, 40),
}

---------------------------------------------------------------------------
-- Primitives
---------------------------------------------------------------------------
local modeles = {}
local function modele(chemin)
  local m = modeles[chemin]
  if not IsValid(m) then
    m = ClientsideModel(chemin, RENDERGROUP_OPAQUE)
    if not IsValid(m) then return end
    m:SetNoDraw(true)
    modeles[chemin] = m
  end
  return m
end

local function dessiner(chemin, pos, ang, echelle, col)
  local m = modele(chemin)
  if not m then return end
  m:SetPos(pos)
  m:SetAngles(ang)
  local mx = Matrix()
  mx:Scale(echelle)
  m:EnableMatrix("RenderMultiply", mx)
  m:SetupBones()
  render.MaterialOverride(MAT_BLANC)
  render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
  if col.a < 255 then render.SetBlend(col.a / 255) end
  m:DrawModel()
  render.SetBlend(1)
  render.SetColorModulation(1, 1, 1)
  render.MaterialOverride(nil)
end

-- Boîte : longueur selon fwd, largeur, hauteur selon up
local function boite(pos, fwd, up, lo, la, ha, col)
  dessiner(M_BOITE, pos, fwd:AngleEx(up), Vector(lo / CUBE, la / CUBE, ha / CUBE), col)
end

local function perpendiculaire(axe)
  local p = axe:Cross(Vector(0, 0, 1))
  if p:LengthSqr() < 0.01 then p = axe:Cross(Vector(1, 0, 0)) end
  p:Normalize()
  return p
end

-- Anneau (garrot, minerve, bandage circulaire) autour d'un axe
local function anneau(pos, axe, r, h, col)
  local p = perpendiculaire(axe)
  dessiner(M_TUBE, pos, p:AngleEx(axe), Vector(r / TUBE_R, r / TUBE_R, h / TUBE_H), col)
end

local function ovoide(pos, fwd, up, lo, la, ha, col)
  dessiner(M_SPHERE, pos, fwd:AngleEx(up), Vector(lo / SPHERE, la / SPHERE, ha / SPHERE), col)
end

-- Câble qui pend entre deux points
local function cable(a, b, larg, col)
  local mil = (a + b) * 0.5 - Vector(0, 0, math.min(10, a:Distance(b) * 0.15))
  render.SetMaterial(MAT_CABLE)
  render.StartBeam(5)
  for i = 0, 4 do
    local t = i / 4
    local p = a * ((1 - t) ^ 2) + mil * (2 * (1 - t) * t) + b * (t * t)
    render.AddBeam(p, larg, t, col)
  end
  render.EndBeam()
end

local function sol(pos, filtre)
  local tr = util.TraceLine({ start = pos + Vector(0, 0, 10), endpos = pos - Vector(0, 0, 90), filter = filtre, mask = MASK_SOLID_BRUSHONLY })
  return tr.Hit and tr.HitPos or (pos - Vector(0, 0, 8))
end

---------------------------------------------------------------------------
-- Squelette du patient
---------------------------------------------------------------------------
local function os_(ent, nom)
  local id = ent:LookupBone(nom)
  if not id then return end
  local m = ent:GetBoneMatrix(id)
  return m and m:GetTranslation()
end

local MEMBRES = {
  brasG = { "ValveBiped.Bip01_L_UpperArm", "ValveBiped.Bip01_L_Forearm", "ValveBiped.Bip01_L_Hand" },
  brasD = { "ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_R_Forearm", "ValveBiped.Bip01_R_Hand" },
  jambeG = { "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_L_Calf", "ValveBiped.Bip01_L_Foot" },
  jambeD = { "ValveBiped.Bip01_R_Thigh", "ValveBiped.Bip01_R_Calf", "ValveBiped.Bip01_R_Foot" },
}

-- Repère du corps : haut (bassin -> tête), gauche (épaule D -> épaule G), avant
local function repere(ent)
  local tete, cou = os_(ent, "ValveBiped.Bip01_Head1"), os_(ent, "ValveBiped.Bip01_Neck1")
  local bassin, thorax = os_(ent, "ValveBiped.Bip01_Pelvis"), os_(ent, "ValveBiped.Bip01_Spine2")
  local eg, ed = os_(ent, "ValveBiped.Bip01_L_UpperArm"), os_(ent, "ValveBiped.Bip01_R_UpperArm")
  if not (tete and cou and bassin and thorax and eg and ed) then return end
  local haut = (cou - bassin):GetNormalized()
  local gauche = (eg - ed):GetNormalized()
  local avant = gauche:Cross(haut):GetNormalized()
  gauche = haut:Cross(avant):GetNormalized()
  local abdo = os_(ent, "ValveBiped.Bip01_Spine1") or LerpVector(0.5, bassin, thorax)
  return { ent = ent, tete = tete, cou = cou, bassin = bassin, thorax = thorax, abdo = LerpVector(0.5, bassin, abdo),
           eg = eg, ed = ed, haut = haut, gauche = gauche, avant = avant }
end

local function membre(ent, zone, cote)
  local def = MEMBRES[zone .. (cote ~= "" and cote or "G")]
  if not def then return end
  local a, b, c = os_(ent, def[1]), os_(ent, def[2]), os_(ent, def[3])
  if a and b and c then return a, b, c end
end

local function cotePos(Rp, cote) return cote == "D" and -1 or 1 end

---------------------------------------------------------------------------
-- Dessin de chaque dispositif
---------------------------------------------------------------------------
local D = {}

D.garrot = function(Rp, z, c)
  local a, b = membre(Rp.ent, z, c)
  if not a then return end
  local axe = (b - a):GetNormalized()
  local pos = LerpVector(z == "bras" and 0.35 or 0.3, a, b)
  local r = z == "bras" and 2.7 or 4.3
  anneau(pos, axe, r, 1.6, COL.noir)
  boite(pos + perpendiculaire(axe) * (r + 0.6), axe, perpendiculaire(axe), 4, 0.8, 0.8, COL.noir) -- tourniquet
  boite(pos + perpendiculaire(axe) * (r + 0.4) + axe * 1.8, axe, perpendiculaire(axe), 1.6, 1.2, 0.2, COL.rouge) -- étiquette
end

D.garrot_jonctionnel = function(Rp, z, c)
  if z == "bassin" then anneau(Rp.bassin, Rp.haut, 9, 4, Color(60, 80, 50)) return end
  local a, b = membre(Rp.ent, z, c)
  if not a then return end
  anneau(LerpVector(0.06, a, b), (b - a):GetNormalized(), z == "bras" and 3.6 or 5.2, 3, Color(60, 80, 50))
end

local function bandage(Rp, z, c, col, ep)
  if z == "bras" or z == "jambe" then
    local a, b = membre(Rp.ent, z, c)
    if not a then return end
    anneau(LerpVector(0.62, a, b), (b - a):GetNormalized(), z == "bras" and 2.9 or 4.6, 5, col)
  elseif z == "tete" then
    anneau(Rp.tete + Rp.haut * 2, Rp.haut, 4.6, 2.6, col)
  elseif z == "cou" then
    anneau(LerpVector(0.3, Rp.cou, Rp.tete), Rp.haut, 3.4, 2.5, col)
  else
    local base = (z == "thorax" and (Rp.thorax + Rp.gauche * cotePos(Rp, c) * 3.5)) or (z == "abdomen" and Rp.abdo) or Rp.bassin
    boite(base + Rp.avant * (ep or 6.2), Rp.haut, Rp.avant, 7, 7, 0.6, col)
  end
end

D.pansement_compressif = function(Rp, z, c) bandage(Rp, z, c, COL.blanc) end
D.pansement_hemostatique = function(Rp, z, c) bandage(Rp, z, c, COL.beige) end
D.champ_humide = function(Rp) boite(Rp.abdo + Rp.avant * 6.4, Rp.haut, Rp.avant, 12, 12, 0.4, Color(200, 225, 245)) end

D.pansement_3_cotes = function(Rp, z, c)
  boite(Rp.thorax + Rp.gauche * cotePos(Rp, c) * 4 + Rp.avant * 6.6, Rp.haut, Rp.avant, 5.5, 5.5, 0.3, COL.clair)
end

D.exsufflation_aiguille = function(Rp, z, c)
  local base = Rp.thorax + Rp.haut * 3 + Rp.gauche * cotePos(Rp, c) * 3.5 + Rp.avant * 6.5
  boite(base + Rp.avant * 1.2, Rp.avant, Rp.haut, 2.4, 0.6, 0.6, COL.orange)
end

D.drainage_thoracique = function(Rp, z, c)
  local s = cotePos(Rp, c)
  local entree = Rp.thorax + Rp.gauche * s * 8.5 - Rp.haut * 1
  local bocal = sol(Rp.bassin + Rp.gauche * s * 26, Rp.ent) + Vector(0, 0, 5)
  boite(bocal, Rp.haut, Vector(0, 0, 1), 7, 4, 10, COL.clair)
  boite(bocal - Vector(0, 0, 2.5), Rp.haut, Vector(0, 0, 1), 6.6, 3.6, 4, Color(150, 20, 20, 200))
  cable(entree, bocal + Vector(0, 0, 5), 0.7, Color(230, 230, 230))
end

D.thoracostomie_doigt = function() end

D.collier_cervical = function(Rp)
  anneau(LerpVector(0.25, Rp.cou, Rp.tete), Rp.haut, 4.5, 5, COL.orange)
  boite(LerpVector(0.25, Rp.cou, Rp.tete) + Rp.avant * 4.2, Rp.haut, Rp.avant, 4.5, 3, 0.5, COL.blanc)
end

D.matelas_coquille = function(Rp)
  local centre = LerpVector(0.45, Rp.bassin, Rp.cou) - Rp.avant * 7.5
  boite(centre - Rp.haut * 8, Rp.haut, Rp.avant, 78, 26, 4, COL.orange)
end

D.couverture_survie = function(Rp)
  local centre = LerpVector(0.35, Rp.bassin, Rp.cou) + Rp.avant * 6.8
  boite(centre - Rp.haut * 10, Rp.haut, Rp.avant, 62, 25, 0.4, COL.or_)
end

D.attelle = function(Rp, z, c)
  local a, b, e = membre(Rp.ent, z, c)
  if not a then return end
  local p, q = b, e -- avant-bras / jambe
  if z == "bras" then p, q = a, b end
  local axe = (q - p):GetNormalized()
  local perp = perpendiculaire(axe)
  local lo = p:Distance(q) * 1.05
  local r = z == "bras" and 3.2 or 4.6
  boite(LerpVector(0.5, p, q) + perp * r, axe, perp, lo, 0.8, 3.2, COL.bleu)
  boite(LerpVector(0.5, p, q) - perp * r, axe, perp, lo, 0.8, 3.2, COL.bleu)
  anneau(LerpVector(0.25, p, q), axe, r + 0.6, 1.2, COL.noir)
  anneau(LerpVector(0.75, p, q), axe, r + 0.6, 1.2, COL.noir)
end

D.attelle_traction = function(Rp, z, c)
  local a, b, e = membre(Rp.ent, "jambe", c)
  if not a then return end
  local axe = (e - a):GetNormalized()
  local perp = perpendiculaire(axe)
  local lo = a:Distance(e) + 14
  boite(LerpVector(0.5, a, e) + axe * 6 + perp * 5.5, axe, perp, lo, 0.9, 1.2, COL.grisClair)
  boite(LerpVector(0.5, a, e) + axe * 6 - perp * 5.5, axe, perp, lo, 0.9, 1.2, COL.grisClair)
  boite(e + axe * 12, perp, axe, 12, 1, 1, COL.grisClair)
  anneau(LerpVector(0.3, a, b), axe, 5.6, 2, COL.noir)
  anneau(LerpVector(0.5, b, e), axe, 4.6, 2, COL.noir)
end

D.ceinture_pelvienne = function(Rp) anneau(Rp.bassin + Rp.haut * 1, Rp.haut, 8.6, 6, COL.noir) end

-- Accès vasculaires et perfusion
local function abord(Rp, tx, z, c)
  local a, b, e = membre(Rp.ent, z, c)
  if not a then return end
  local pos
  if tx == "vvp" then pos = (z == "bras") and LerpVector(0.7, b, e) or LerpVector(0.8, b, e)
  else pos = (z == "jambe") and LerpVector(0.12, b, e) or LerpVector(0.12, a, b) end
  local axe = (e - a):GetNormalized()
  local perp = perpendiculaire(axe)
  local r = z == "bras" and 2.4 or 3.8
  boite(pos + perp * r, axe, perp, tx == "vvp" and 2.2 or 2, tx == "vvp" and 1.6 or 2, 0.5, tx == "vvp" and COL.blanc or COL.orange)
  return pos + perp * (r + 0.4)
end
D.vvp = function(Rp, z, c) Rp.abord = abord(Rp, "vvp", z, c) or Rp.abord end
D.vio = function(Rp, z, c) Rp.abord = abord(Rp, "vio", z, c) or Rp.abord end

local function perfusion(Rp)
  if not Rp.abord then return end
  local base = sol(Rp.cou + Rp.gauche * 24, Rp.ent)
  local haut = base + Vector(0, 0, 62)
  boite(base + Vector(0, 0, 31), Vector(1, 0, 0), Vector(0, 0, 1), 0.7, 0.7, 62, COL.grisClair) -- pied
  boite(base + Vector(0, 0, 0.5), Vector(1, 0, 0), Vector(0, 0, 1), 12, 1, 1, COL.grisClair)
  boite(base + Vector(0, 0, 0.5), Vector(0, 1, 0), Vector(0, 0, 1), 12, 1, 1, COL.grisClair)
  local poche = haut - Vector(0, 0, 6)
  boite(poche, Vector(1, 0, 0), Vector(0, 0, 1), 1.6, 5, 8, Rp.transfusion and Color(150, 20, 25, 220) or COL.clair)
  cable(poche - Vector(0, 0, 4), Rp.abord, 0.4, Color(230, 240, 255))
end

-- Voies aériennes et ventilation
local function bouche(Rp) return Rp.tete + Rp.avant * 4.6 - Rp.haut * 1.2 end

D.canule_guedel = function(Rp) boite(bouche(Rp) + Rp.avant * 0.6, Rp.avant, Rp.haut, 1, 2, 1, COL.blanc) end
D.cricothyroidotomie = function(Rp)
  boite(LerpVector(0.5, Rp.cou, Rp.tete) + Rp.avant * 3.6, Rp.avant, Rp.haut, 2.5, 1.2, 1.2, COL.blanc)
end
D.iot = function(Rp)
  local m = bouche(Rp)
  render.SetMaterial(MAT_CABLE)
  render.DrawBeam(m, m + Rp.avant * 6 + Rp.haut * 1.5, 0.9, 0, 1, COL.blanc)
  boite(m + Rp.avant * 1.2, Rp.gauche, Rp.avant, 6, 1, 0.3, Color(240, 240, 240))
  Rp.sortieVA = m + Rp.avant * 6 + Rp.haut * 1.5
end

local function masque(Rp, col)
  ovoide(bouche(Rp) + Rp.avant * 0.6 + Rp.haut * 1.2, Rp.avant, Rp.haut, 3, 5.5, 7, col)
end

D.o2_mhc = function(Rp)
  masque(Rp, COL.vertO2)
  ovoide(bouche(Rp) + Rp.avant * 3 - Rp.haut * 7, Rp.haut, Rp.avant, 7, 5, 4, COL.vertO2) -- réservoir
  local bouteille = sol(Rp.tete + Rp.gauche * 20 + Rp.haut * 10, Rp.ent)
  boite(bouteille + Vector(0, 0, 11), Vector(0, 0, 1), Vector(1, 0, 0), 22, 5.5, 5.5, COL.vert)
  boite(bouteille + Vector(0, 0, 23), Vector(0, 0, 1), Vector(1, 0, 0), 2.5, 2.5, 2.5, COL.grisClair)
  cable(bouteille + Vector(0, 0, 23), bouche(Rp) + Rp.avant * 2 - Rp.haut * 3, 0.5, Color(160, 230, 170))
end

D["~bavu"] = function(Rp)
  local sortie = Rp.sortieVA
  if not sortie then masque(Rp, Color(220, 235, 255, 170)) sortie = bouche(Rp) + Rp.avant * 3 end
  local phase = (CurTime() % 6) / 6
  local presse = phase < 0.15 and math.sin(phase / 0.15 * math.pi) or 0
  local dir = (Rp.avant + Rp.haut * 0.6):GetNormalized()
  local centre = sortie + dir * 9
  ovoide(centre, dir, Rp.gauche:Cross(dir), 14, 7.5 - presse * 2.5, 7.5 - presse * 2.5, COL.bleuBAVU)
  boite(sortie + dir * 1.5, dir, Rp.haut, 3, 2, 2, Color(240, 240, 240))
  ovoide(centre + dir * 11, dir, Rp.haut, 8, 6, 6, Color(200, 230, 200, 140)) -- réservoir d'O2
end

-- Électrodes, défibrillateur, scope
local function patchs(Rp)
  local avant = Rp.avant * 6.6
  return {
    Rp.thorax + Rp.haut * 4 - Rp.gauche * 4 + avant,   -- sous-clavière droite
    Rp.thorax - Rp.haut * 3 + Rp.gauche * 6.5 + Rp.avant * 3.5, -- apex (latéral gauche)
  }
end

D.electrodes_defib = function(Rp)
  local p = patchs(Rp)
  for _, x in ipairs(p) do
    boite(x, Rp.haut, Rp.avant, 6, 4.5, 0.4, COL.blanc)
    boite(x + Rp.avant * 0.1, Rp.haut, Rp.avant, 5, 3.5, 0.4, Color(230, 80, 60))
  end
  local appareil = sol(Rp.bassin + Rp.gauche * 22 + Rp.haut * 8, Rp.ent) + Vector(0, 0, 3.5)
  boite(appareil, Rp.haut, Vector(0, 0, 1), 12, 10, 7, COL.defib)
  boite(appareil + Vector(0, 0, 3.6), Rp.haut, Vector(0, 0, 1), 6, 5, 0.2, Color(30, 30, 30))
  boite(appareil + Vector(0, 0, 3.7) + Rp.haut * 4, Rp.haut, Vector(0, 0, 1), 1.5, 1.5, 0.3, (CurTime() % 1 < 0.5) and Color(40, 255, 60) or Color(20, 60, 20))
  for _, x in ipairs(p) do cable(appareil + Vector(0, 0, 2), x, 0.5, Color(40, 40, 40)) end
end

local ecg = {} -- générateur et balayage par patient

local function positionScope(Rp)
  local base = sol(Rp.tete - Rp.gauche * 24 + Rp.haut * 6, Rp.ent)
  return base + Vector(0, 0, 6)
end

D.scope = function(Rp)
  local pos = positionScope(Rp)
  local vers = (EyePos() - pos)
  vers.z = 0
  vers:Normalize()
  boite(pos, vers, Vector(0, 0, 1), 5, 15, 11, COL.gris)
  boite(pos - Vector(0, 0, 5.5), vers, Vector(0, 0, 1), 7, 12, 1, COL.gris)
  for _, d in ipairs({ { 3.5, 3 }, { -3, 4 }, { 1, -4.5 } }) do
    local x = Rp.thorax + Rp.haut * d[1] + Rp.gauche * d[2] + Rp.avant * 6.5
    boite(x, Rp.haut, Rp.avant, 1.6, 1.6, 0.3, COL.blanc)
    cable(pos - vers * 2, x, 0.3, Color(220, 220, 220))
  end
  if Rp.capno then
    cable(pos - vers * 2 + Vector(0, 0, 3), Rp.sortieVA or (bouche(Rp) + Rp.avant * 2), 0.35, Color(240, 230, 120))
  end
  Rp.ecran = { pos = pos + vers * 2.6 + Vector(0, 0, 0.5), vers = vers }
end
D.capno = function(Rp) Rp.capno = true end
D.sonde_temp = function() end

-- Ordre : la sonde d'intubation avant le BAVU, le scope à la fin (câbles)
local ORDRE = { iot = 1, cricothyroidotomie = 1, capno = 1, vvp = 2, vio = 2, ["~bavu"] = 3, scope = 4, electrodes_defib = 4 }

---------------------------------------------------------------------------
-- Écran du scope posé au sol (3D2D)
---------------------------------------------------------------------------
local function parseVit(s)
  if s == "" then return end
  local p = string.Explode("|", s)
  local spo2 = tonumber(p[2]) or -1
  return { fc = tonumber(p[1]) or 0, spo2 = spo2 >= 0 and spo2 or nil, rythme = p[3] or "RS", tas = tonumber(p[4]) or -1,
           tad = tonumber(p[5]) or -1, etco2 = tonumber(p[6]) or 0, capno = p[7] == "1", mce = p[8] == "1", fr = tonumber(p[9]) or 0, perf = 1 }
end

local LARG_ECRAN = 330
local function dessinerEcran(patient, Rp, S)
  local E = ecg[patient]
  if not E then E = { gen = MEDIC.NouveauGenerateur(), buf = {}, x = 0, acc = 0, t = RealTime(), alarmeT = 0 } ecg[patient] = E end
  local now = RealTime()
  local dt = math.min(now - E.t, 0.2)
  E.t = now
  local bip = E.gen:Programmer(now, S)
  -- balayage
  E.acc = E.acc + dt * 80
  local n = math.floor(E.acc)
  E.acc = E.acc - n
  for i = 1, n do
    E.x = E.x % LARG_ECRAN + 1
    E.buf[E.x] = E.gen:ECG(now - (n - i) / 80, S)
  end
  -- sons : bip QRS dont la hauteur suit la SpO2, alarmes
  local ecouteDossier = IsValid(MEDIC.Menu) and MEDIC.FichePatient == patient
  local proche = EyePos():DistToSqr(Rp.ecran.pos) < 700 * 700
  if proche and not ecouteDossier then
    if bip and S.fc > 0 and S.rythme ~= "FV" and S.rythme ~= "ASYSTOLIE" then
      sound.Play("medic/bip.wav", Rp.ecran.pos, 65, S.spo2 and math.Clamp(S.spo2, 60, 100) or 85, 0.45)
    end
    local grave = S.rythme == "FV" or S.rythme == "TVSP" or S.rythme == "ASYSTOLIE" or (S.fc > 0 and S.fc < 40)
    local moyen = (S.spo2 and S.spo2 < 90) or S.fc > 140 or (S.tas > 0 and S.tas < 90)
    if C.AlarmesSonores ~= false and (grave or moyen) and now > E.alarmeT then
      E.alarmeT = now + (grave and 1.6 or 4)
      sound.Play(grave and "medic/alarme_haute.wav" or "medic/alarme_moyenne.wav", Rp.ecran.pos, 68, 100, 0.5)
    end
  end
  -- dessin
  local ang = Rp.ecran.vers:Angle()
  ang:RotateAroundAxis(ang:Up(), 90)
  ang:RotateAroundAxis(ang:Forward(), 90)
  local largeur = 14
  cam.Start3D2D(Rp.ecran.pos + ang:Forward() * (-largeur / 2) + ang:Right() * (-4.6), ang, largeur / 420)
    draw.RoundedBox(6, 0, 0, 420, 250, COL.ecran)
    local ecgCol = Color(60, 255, 90)
    local prev
    for i = 1, LARG_ECRAN do
      local v = E.buf[i]
      if v and math.abs(i - E.x) > 3 then
        local py = 90 - v * 55
        if prev then surface.SetDrawColor(ecgCol) surface.DrawLine(10 + i - 1, prev, 10 + i, py) end
        prev = py
      else prev = nil end
    end
    local arret = S.rythme == "FV" or S.rythme == "ASYSTOLIE" or S.rythme == "TVSP"
    draw.SimpleText(arret and "---" or tostring(S.fc), "MedicTitre", 410, 10, ecgCol, TEXT_ALIGN_RIGHT)
    draw.SimpleText("FC", "MedicPetit", 410, 52, ecgCol, TEXT_ALIGN_RIGHT)
    draw.SimpleText("SpO2 " .. (S.spo2 or "?"), "MedicMoyen", 12, 160, Color(60, 220, 255))
    draw.SimpleText("PNI " .. (S.tas > 0 and (S.tas .. "/" .. S.tad) or "-/-"), "MedicMoyen", 12, 192, Color(255, 120, 120))
    if S.capno then draw.SimpleText("EtCO2 " .. S.etco2 .. "  FR " .. S.fr, "MedicMoyen", 12, 222, Color(255, 230, 60)) end
    if arret or (S.spo2 and S.spo2 < 90) then
      if now % 1 < 0.6 then
        draw.SimpleText(arret and S.rythme or "SpO2 !", "MedicMoyen", 408, 200, Color(255, 40, 40), TEXT_ALIGN_RIGHT)
      end
    end
  cam.End3D2D()
end

---------------------------------------------------------------------------
-- Boucle de rendu
---------------------------------------------------------------------------
local cacheProps = {}
local function parseProps(s)
  local c = cacheProps[s]
  if c then return c end
  c = {}
  for part in string.gmatch(s, "[^;]+") do
    if part:sub(1, 1) == "!" then
      local z, co, n = part:sub(2):match("^([^:]*):([^:]*):(%d)$")
      c[#c + 1] = { saign = true, z = z, c = co, n = tonumber(n) or 1 }
    elseif part:sub(1, 1) == "+" then
      c[#c + 1] = { perf = part:sub(2) }
    else
      local tx, z, co = part:match("^([^:]*):([^:]*):([^:]*)$")
      if tx then c[#c + 1] = { tx = tx, z = z, c = co } end
    end
  end
  table.sort(c, function(a, b) return (ORDRE[a.tx or ""] or 2) < (ORDRE[b.tx or ""] or 2) end)
  if table.Count(cacheProps) > 300 then cacheProps = {} end
  cacheProps[s] = c
  return c
end

local patients, majListe = {}, 0
local function listePatients()
  if RealTime() < majListe then return patients end
  majListe = RealTime() + 1
  patients = {}
  for _, p in ipairs(player.GetAll()) do patients[#patients + 1] = p end
  for _, e in ipairs(ents.FindByClass("prop_ragdoll")) do if MEDIC.EstMannequin(e) then patients[#patients + 1] = e end end
  return patients
end

local sang = {}
local function saigner(patient, Rp, s)
  local k = patient:EntIndex() .. s.z .. s.c
  local now = CurTime()
  if (sang[k] or 0) > now then return end
  sang[k] = now + math.Rand(0.5, 1.1) / s.n
  local pos = MEDIC.PosZone(Rp.ent, s.z, s.c ~= "" and s.c or nil)
  if not pos then return end
  local ed = EffectData()
  ed:SetOrigin(pos + Rp.avant * 3)
  ed:SetNormal(Vector(0, 0, -1))
  ed:SetScale(s.n)
  util.Effect("BloodImpact", ed)
  if s.n >= 2 and math.random() < 0.25 then util.Decal("Blood", pos, pos - Vector(0, 0, 60), Rp.ent) end
end

hook.Add("PostDrawOpaqueRenderables", "MEDIC_Props", function(profondeur, ciel)
  if profondeur or ciel then return end
  local moi = LocalPlayer()
  local oeil = EyePos()
  for _, p in ipairs(listePatients()) do
    if IsValid(p) and MEDIC.EnVie(p) then
      local s = p:GetNWString("MedicProps", "")
      local vit = p:GetNWString("MedicVit", "")
      if s ~= "" or vit ~= "" then
        local ent = MEDIC.CorpsVisible and MEDIC.CorpsVisible(p) or p
        if IsValid(ent) and not ent:IsDormant() and ent:GetPos():DistToSqr(oeil) < DISTANCE * DISTANCE
          and not (ent == moi and not moi:ShouldDrawLocalPlayer()) then
          ent:SetupBones()
          local Rp = repere(ent)
          if Rp then
            local liste = parseProps(s)
            for _, x in ipairs(liste) do if x.perf == "transfusion" then Rp.transfusion = true end end
            local perf = false
            for _, x in ipairs(liste) do
              if x.saign then saigner(p, Rp, x)
              elseif x.perf then perf = true
              elseif D[x.tx] then
                local ok, err = pcall(D[x.tx], Rp, x.z, x.c)
                if not ok then ErrorNoHalt("[Medic] props " .. tostring(x.tx) .. " : " .. tostring(err) .. "\n") D[x.tx] = nil end
              end
            end
            if perf then perfusion(Rp) end
            local S = parseVit(vit)
            if S and Rp.ecran then dessinerEcran(p, Rp, S) end
          end
        end
      end
    end
  end
end)

---------------------------------------------------------------------------
-- Animations des soignants (vues par tous)
---------------------------------------------------------------------------
local anim = {}
hook.Add("Think", "MEDIC_AnimSoignants", function()
  local now = CurTime()
  for _, ply in ipairs(player.GetAll()) do
    if ply ~= LocalPlayer() or ply:ShouldDrawLocalPlayer() then
      local cont = ply:GetNWString("MedicContinu", "")
      local occupe = ply:GetNWFloat("MedicActFin", 0) > now
      local periode = (cont == "mce" and 0.55) or (cont == "bavu" and 6) or (cont ~= "" and 3) or (occupe and 2.2) or nil
      if periode and now >= (anim[ply] or 0) then
        anim[ply] = now + periode
        local act = (cont == "mce" and ACT_GMOD_GESTURE_ITEM_DROP) or (cont == "bavu" and ACT_GMOD_GESTURE_ITEM_GIVE) or ACT_GMOD_GESTURE_ITEM_PLACE
        ply:AnimRestartGesture(GESTURE_SLOT_CUSTOM, act, true)
        if cont == "mce" then ply:AnimSetGestureWeight(GESTURE_SLOT_CUSTOM, 1) end
      end
    end
  end
end)
