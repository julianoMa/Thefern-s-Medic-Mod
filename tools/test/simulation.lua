--[[ Banc d'essai hors GMod (LuaJIT) : bouchons minimaux de l'API GMod, chargement des
     fichiers partagés + serveur, puis scénarios. Usage : luajit tools/test/simulation.lua
     Ce n'est PAS un test en jeu : il attrape les erreurs Lua et vérifie la logique. ]]
local RACINE = (arg and arg[0] or ""):gsub("tools/test/simulation.lua$", "")
if RACINE == "" then RACINE = "./" end
math.randomseed(tonumber(os.getenv("SEED") or "") or 42)

SERVER, CLIENT = true, false
local now = 0
function CurTime() return now end
function RealTime() return now end
function FrameTime() return 0.1 end
function AddCSLuaFile() end
function include(f) return dofile(RACINE .. "lua/" .. f) end
function MsgC(...) end
function ErrorNoHalt(e) io.stderr:write("ERREUR: " .. tostring(e) .. "\n") ERREURS = (ERREURS or 0) + 1 end
function print2(...) print(...) end
resource = { AddWorkshop = function() end, AddSingleFile = function() end }
file = { Exists = function() return false end, Find = function() return {}, {} end }
bit = require("bit")
function IsValid(x) return x ~= nil and x ~= false and (type(x) ~= "table" or not x.__invalide) and (type(x) ~= "table" or x.IsValid == nil or x:IsValid()) end
NULL = { __invalide = true, IsValid = function() return false end }

function Color(r, g, b, a) return { r = r, g = g, b = b, a = a or 255 } end
local VecMT = {}
VecMT.__index = VecMT
function Vector(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, VecMT) end
VecMT.__add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end
VecMT.__sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end
VecMT.__mul = function(a, b) if type(a) == "number" then a, b = b, a end return Vector(a.x * b, a.y * b, a.z * b) end
function VecMT:Distance(b) return math.sqrt((self.x - b.x) ^ 2 + (self.y - b.y) ^ 2 + (self.z - b.z) ^ 2) end
function VecMT:DistToSqr(b) return self:Distance(b) ^ 2 end
function VecMT:IsZero() return self.x == 0 and self.y == 0 and self.z == 0 end
function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
function Angle(p, y, r) return { p = p, y = y, r = r } end

function math.Clamp(x, a, b) return math.max(a, math.min(b, x)) end
function math.Rand(a, b) return a + math.random() * (b - a) end
function math.Round(x, d) local m = 10 ^ (d or 0) return math.floor(x * m + 0.5) / m end
function string.Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function string.Replace(s, a, b) return (s:gsub(a:gsub("%p", "%%%0"), (b:gsub("%%", "%%%%")))) end
function table.HasValue(t, v) for _, x in pairs(t) do if x == v then return true end end return false end
function table.KeyFromValue(t, v) for k, x in pairs(t) do if x == v then return k end end end
function table.Copy(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and table.Copy(v) or v end return o end
function Lerp(t, a, b) return a + (b - a) * t end

local hooks = {}
hook = {
  Add = function(ev, id, fn) hooks[ev] = hooks[ev] or {} hooks[ev][id] = fn end,
  Run = function(ev, ...) for _, fn in pairs(hooks[ev] or {}) do local r = fn(...) if r ~= nil then return r end end end,
}
local timers = {}
timer = {
  Simple = function(d, fn) table.insert(timers, { t = now + d, fn = fn }) end,
  Create = function(id, d, rep, fn) table.insert(timers, { t = now + d, fn = fn, rep = d, id = id }) end,
}
local recv = {}
net = setmetatable({ Receive = function(n, fn) recv[n] = fn end }, { __index = function() return function() end end })
util = {
  AddNetworkString = function() end,
  CRC = function(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 4294967291 end return tostring(h) end,
  TableToJSON = function() return "{}" end, Compress = function(s) return s end,
  TraceHull = function(t) return { HitPos = t.endpos } end, IsValidModel = function() return true end,
}
concommand = { Add = function() end }
undo = { Create = function() end, AddEntity = function() end, SetPlayer = function() end, Finish = function() end }
game = { GetWorld = function() return NULL end }
function DamageInfo()
  local d = {}
  function d:SetDamage(m) self.m = m end
  function d:SetDamageType(t) self.t = t end
  function d:SetDamagePosition(p) self.pos = p end
  function d:SetAttacker() end function d:SetInflictor() end function d:SetDamageForce() end
  function d:GetDamage() return self.m end
  function d:IsDamageType(f) return bit.band(self.t, f) ~= 0 end
  function d:GetDamagePosition() return self.pos end
  function d:GetAttacker() return nil end
  function d:IsExplosionDamage() return bit.band(self.t, DMG_BLAST) ~= 0 end
  function d:ScaleDamage(k) self.m = self.m * k end
  return d
end
os.date = os.date
DMG_GENERIC, DMG_CRUSH, DMG_BULLET, DMG_SLASH, DMG_BURN, DMG_VEHICLE, DMG_FALL, DMG_BLAST, DMG_CLUB, DMG_SHOCK, DMG_SONIC = 0, 1, 2, 4, 8, 16, 32, 64, 128, 256, 512
DMG_ENERGYBEAM, DMG_DROWN, DMG_PARALYZE, DMG_NERVEGAS, DMG_POISON, DMG_RADIATION, DMG_ACID, DMG_SLOWBURN = 1024, 16384, 32768, 65536, 131072, 262144, 1048576, 2097152
DMG_PHYSGUN, DMG_PLASMA, DMG_AIRBOAT, DMG_DISSOLVE, DMG_BLAST_SURFACE, DMG_DIRECT, DMG_BUCKSHOT, DMG_SNIPER, DMG_MISSILEDEFENSE = 8388608, 16777216, 33554432, 67108864, 134217728, 268435456, 536870912, 1073741824, 2147483648
DMG_NEVERGIB, DMG_ALWAYSGIB, DMG_REMOVENORAGDOLL, DMG_PREVENT_PHYSICS_FORCE, DMG_DROWNRECOVER = 4096, 8192, 4194304, 2048, 524288
HITGROUP_HEAD, HITGROUP_CHEST, HITGROUP_STOMACH, HITGROUP_LEFTARM, HITGROUP_RIGHTARM, HITGROUP_LEFTLEG, HITGROUP_RIGHTLEG, HITGROUP_GEAR = 1, 2, 3, 4, 5, 6, 7, 10
OBS_MODE_CHASE, COLLISION_GROUP_WEAPON = 5, 11

-- objet bouchon : toute méthode inconnue est une fonction vide
local function bouchon(champs)
  local o = champs or {}
  o.nw = {}
  return setmetatable(o, { __index = function(t, k)
    if k:match("^Medic") or k:match("^_") or k:match("^%l") then return nil end
    if k:match("^GetNW") then return function(self, n, def) local v = self.nw[n] if v == nil then return def end return v end end
    if k:match("^SetNW") then return function(self, n, v) self.nw[n] = v end end
    return function() end
  end })
end
local joueurs = {}
local function nouveauJoueur(nom, id)
  local p = bouchon({ nom = nom, id = id, vivant = true, pos = Vector(id * 50, 0, 0), hp = 100, arme = nil, groupe = "superadmin" })
  function p:Nick() return self.nom end
  function p:UserID() return self.id end
  function p:Alive() return self.vivant end
  function p:IsPlayer() return true end
  function p:IsValid() return true end
  function p:GetPos() return self.pos end
  function p:WorldSpaceCenter() return self.pos + Vector(0, 0, 40) end
  function p:GetRight() return Vector(0, -1, 0) end
  function p:GetShootPos() return self.pos + Vector(0, 0, 64) end
  function p:Health() return self.hp end
  function p:SetHealth(h) self.hp = h end
  function p:GetMaxHealth() return 100 end
  function p:GetWeapons() return {} end
  function p:GetActiveWeapon() return self.arme end
  function p:GetUserGroup() return self.groupe end
  function p:Kill() self.vivant = false hook.Run("PlayerDeath", self) print("   >>> " .. self.nom .. " est mort") end
  function p:Spawn() self.vivant = true hook.Run("PlayerSpawn", self) end
  function p:InVehicle() return false end
  function p:GetModel() return "models/player/kleiner.mdl" end
  function p:EyeAngles() return Angle(0, 0, 0) end
  function p:GetVelocity() return Vector(0, 0, 0) end
  function p:GetNumBodyGroups() return 0 end
  function p:GetPhysicsObjectCount() return 0 end
  function p:LookupBone() return nil end
  joueurs[#joueurs + 1] = p
  hook.Run("PlayerInitialSpawn", p)
  return p
end
player = { GetAll = function() return joueurs end }
ents = {
  Create = function(cls)
    local e = bouchon({ cls = cls, pos = Vector(0, 0, 0) })
    function e:IsValid() return not self.supprime end
    function e:Remove() self.supprime = true end
    function e:GetPos() return self.pos end
    function e:SetPos(p) self.pos = p end
    function e:GetClass() return self.cls end
    function e:GetPhysicsObjectCount() return 0 end
    function e:IsPlayer() return false end
    function e:EntIndex() return 500 end
    function e:WorldSpaceCenter() return self.pos end
    function e:GetRight() return Vector(0, -1, 0) end
    function e:LookupBone() return nil end
    function e:TakeDamageInfo(d) hook.Run("EntityTakeDamage", self, d) end
    return e
  end,
  FindInSphere = function() return APPAREILS or {} end,
}

local function degats(montant, type_, pos, attaquant)
  local d = { m = montant, t = type_, pos = pos or Vector(0, 0, 0) }
  function d:GetDamage() return self.m end
  function d:IsDamageType(f) return bit.band(self.t, f) ~= 0 end
  function d:GetDamagePosition() return self.pos end
  function d:GetAttacker() return attaquant end
  function d:IsExplosionDamage() return bit.band(self.t, DMG_BLAST) ~= 0 end
  function d:ScaleDamage(k) self.m = self.m * k end
  return d
end

-- chargement
dofile(RACINE .. "lua/autorun/sh_medic_chargement.lua")

-- Joueur automatique des QTE : réussit chaque épreuve 0,5 s après son ouverture,
-- et envoie un rythme parfait pendant les gestes continus
local QTEAuto = true
local function joueurQTE()
  if not QTEAuto then return end
  for _, ply in ipairs(player.GetAll()) do
    local A = ply.MedicAction
    if A and A.types and now >= A.pret + 0.5 then
      local seq, k = { 1, A.faites + 1 }, 0
      net.ReadUInt = function() k = k + 1 return seq[k] end
      net.ReadBool = function() return true end
      recv.MEDIC_QTE(0, ply)
    end
    if ply.MedicContinu and (ply.qteT or 0) + 1 <= now then
      ply.qteT = now
      local seq, k = { 2, 100 }, 0
      net.ReadUInt = function() k = k + 1 return seq[k] end
      recv.MEDIC_QTE(0, ply)
    end
  end
end

local function avancer(sec)
  for _ = 1, sec * 4 do
    now = now + 0.25
    joueurQTE()
    for _, fn in pairs(hooks.Think or {}) do fn() end
    local i = 1
    while i <= #timers do
      local t = timers[i]
      if now >= t.t then
        if t.rep then t.t = now + t.rep else table.remove(timers, i) i = i - 1 end
        t.fn()
      end
      i = i + 1
    end
  end
end
local function etat(p, titre)
  local P = MEDIC.Etat(p)
  local V = P.vit
  print(string.format("  [%5ds] %-28s vol %4d (-%2d%%) FC %3d TA %3d/%3d FR %2d SpO2 %3d T %.1f GCS %2d EVA %2d %s%s",
    now, titre or "", P.volume, P.perte_pct or 0, V.fc, V.tas, V.tad, V.fr, V.spo2, V.temp, V.gcs, V.douleur, V.rythme, P.acr and " ACR" or ""))
end
local function liste(p)
  for _, i in ipairs(MEDIC.Etat(p).blessures) do
    local pend = {}
    for _, x in ipairs(i.pending) do pend[#pend + 1] = x.id end
    print(string.format("      %s %-28s %-8s int=%4dml %s", i.gueri and "✓" or "•", i.blessure, i.zone .. (i.cote or ""), i.perte_int_ml, table.concat(pend, ",")))
  end
end
local function action(soignant, typ, patient, ...)
  local args = { ... }
  local k = 0
  net.ReadUInt = function() k = k + 1 return args[k] end
  net.ReadEntity = function() return patient end
  net.ReadString = function() k = k + 1 return args[k] end
  soignant.MedicNetT = 0
  recv.MEDIC_Action(0, soignant)
end
local sac = { GetClass = function() return "weapon_medic_sac" end, IsValid = function() return true end }
local function geste(s, p, tx, zone, cote) action(s, 1, p, 1, MEDIC.GesteIdx[tx], MEDIC.ZoneIdx[zone or ""] or 0, cote == "G" and 1 or cote == "D" and 2 or 0) end
local function medoc(s, p, id, pres, voie) action(s, 2, p, 2, MEDIC.MedicamentIdx[id], pres, MEDIC.VoieIdx[voie]) end
local function examen(s, p, ex) action(s, 4, p, 4, ex) end
local function defib(s, p, cmd, val) action(s, 5, p, 5, cmd, val or 0) end

local verifs, echecs = 0, 0
local function verifier(cond, msg) verifs = verifs + 1 if not cond then echecs = echecs + 1 print("  ÉCHEC : " .. msg) else print("  ok : " .. msg) end end

------------------------------------------------------------------------
print("\n== Scénario 1 : balle dans le thorax, pneumothorax, exsufflation")
local soignant = nouveauJoueur("Soignant", 1)
soignant.arme = sac
local bless = nouveauJoueur("Blesse", 2)
soignant.pos = Vector(60, 0, 0)
bless.MedicLastHit = { hg = HITGROUP_CHEST, t = now }
hook.Run("EntityTakeDamage", bless, degats(30, DMG_BULLET, Vector(100, -10, 40)))
MEDIC.AjouterBlessure(bless, { blessure = "pneumothorax_simple", zone = "thorax", cote = "D", mecanisme = "BALLE" })
liste(bless)
avancer(30) etat(bless, "30 s après le tir")
geste(soignant, bless, "scope") avancer(10)
geste(soignant, bless, "o2_mhc") avancer(6)
examen(soignant, bless, "ventilation") avancer(7)
local c = MEDIC.Etat(bless).constats[1]
verifier(c and #c.l > 0, "bilan ventilation produit des constats")
for _, l in ipairs(c and c.l or {}) do print("      > " .. l) end
geste(soignant, bless, "exsufflation_aiguille", "thorax", "D") avancer(12)
verifier(not MEDIC.APlaie(MEDIC.Etat(bless), "pneumothorax_simple", true), "pneumothorax guéri par exsufflation")
etat(bless, "après exsufflation")

------------------------------------------------------------------------
print("\n== Scénario 2 : hémorragie artérielle de jambe, garrot, remplissage")
local b2 = nouveauJoueur("Jambe", 3)
b2.pos = Vector(60, 10, 0)
MEDIC.AjouterBlessure(b2, { blessure = "hemorragie_arterielle", zone = "jambe", cote = "G", mecanisme = "BALLE" })
avancer(240) etat(b2, "4 min sans soin")
local perteAvant = MEDIC.Etat(b2).perte_pct
verifier(perteAvant > 15, "perte sanguine significative sans garrot (" .. math.floor(perteAvant) .. " %)")
geste(soignant, b2, "garrot", "jambe", "G") avancer(10)
geste(soignant, b2, "vvp", "bras", "D") avancer(14)
medoc(soignant, b2, "remplissage", 2, "IV") avancer(8)
local v1 = MEDIC.Etat(b2).volume
avancer(120) etat(b2, "garrot + remplissage")
verifier(MEDIC.Etat(b2).volume >= v1 - 5, "le garrot stoppe la perte et le soluté remonte le volume")

------------------------------------------------------------------------
print("\n== Scénario 3 : ACR en FV, MCE, choc, adrénaline, amiodarone")
local b3 = nouveauJoueur("Arret", 4)
b3.pos = Vector(60, -10, 0)
MEDIC.DeclencherACR(b3, "FV")
avancer(2) etat(b3, "FV")
verifier(MEDIC.Etat(b3).acr ~= nil, "patient en ACR")
geste(soignant, b3, "electrodes_defib") avancer(7)
geste(soignant, b3, "vio", "jambe", "D") avancer(9)
local racs = false
for cycle = 1, 6 do
  if not MEDIC.Etat(b3).acr then racs = true break end
  geste(soignant, b3, "mce") avancer(60)
  action(soignant, 6, b3, 6) -- arrêt du massage
  defib(soignant, b3, 5) -- mode DAE
  defib(soignant, b3, 1) avancer(6)
  defib(soignant, b3, 3) avancer(1)
  if cycle == 2 then medoc(soignant, b3, "adrenaline", 1, "IO") avancer(7) end
  if cycle == 3 then medoc(soignant, b3, "amiodarone", 1, "IO") avancer(7) end
  etat(b3, "cycle " .. cycle)
end
racs = racs or not MEDIC.Etat(b3).acr
print("  RACS obtenu : " .. tostring(racs) .. " (aléatoire, 35 % par choc)")

------------------------------------------------------------------------
print("\n== Scénario 4 : morphine en surdosage, naloxone")
local b4 = nouveauJoueur("Morphine", 5)
b4.pos = Vector(60, 20, 0)
MEDIC.AjouterBlessure(b4, { blessure = "fracture_femur", zone = "jambe", cote = "D", mecanisme = "CHUTE" })
geste(soignant, b4, "vvp", "bras", "G") avancer(14)
if not MEDIC.ADispositif(MEDIC.Etat(b4), "vvp") then geste(soignant, b4, "vvp", "bras", "G") avancer(14) end
avancer(10) etat(b4, "fémur")
for _ = 1, 6 do medoc(soignant, b4, "morphine", 2, "IV") avancer(7) end
avancer(150) etat(b4, "6 x 5 mg de morphine")
verifier(MEDIC.Etat(b4).vit.fr < 12, "dépression respiratoire sous morphine")
medoc(soignant, b4, "naloxone", 2, "IV") avancer(60) etat(b4, "après naloxone")

------------------------------------------------------------------------
print("\n== Scénario 5 : explosion (plusieurs zones), imagerie scanner")
local b5 = nouveauJoueur("Explosion", 6)
b5.pos = Vector(60, 30, 0)
hook.Run("EntityTakeDamage", b5, degats(60, DMG_BLAST, Vector(0, 0, 0)))
liste(b5)
avancer(60)
local IM = MEDIC.Imaging
for _, z in ipairs({ "thorax", "abdomen", "tete" }) do
  local layers, crs = IM.Compute(b5, "scanner", z, 1)
  print(string.format("    scanner %-8s : %d calque(s) — %s", z, #layers, table.concat(crs, " | ")))
end
local layers = IM.Compute(b5, "echo", "thorax", 1)
verifier(type(layers) == "table", "calcul de l'écho thorax")

------------------------------------------------------------------------
print("\n== Scénario 6 : balle de sniper dans la tête")
local b6 = nouveauJoueur("Sniper", 7)
b6.pos = Vector(60, 40, 0)
b6.MedicLastHit = { hg = HITGROUP_HEAD, t = now }
hook.Run("EntityTakeDamage", b6, degats(120, DMG_BULLET + DMG_SNIPER, Vector(60, 40, 70)))
avancer(2)
etat(b6, "tête")
print("  incompatible avec la vie : " .. tostring(MEDIC.Etat(b6).incompatible))

------------------------------------------------------------------------
print("\n== Scénario 7 : 40 minutes de simulation sur des blessures tirées au hasard")
local b7 = nouveauJoueur("Hasard", 8)
for _, t in ipairs({ DMG_BULLET, DMG_SLASH, DMG_CLUB, DMG_BURN, DMG_FALL, DMG_SHOCK, DMG_POISON, DMG_DROWN, DMG_CRUSH, DMG_VEHICLE }) do
  hook.Run("EntityTakeDamage", b7, degats(25, t, Vector(0, 0, 0)))
end
liste(b7)
avancer(2400)
etat(b7, "après 40 min")
------------------------------------------------------------------------
print("\n== Scénario 8 : tous les examens, plaie soufflante, PSE, bloc, réinitialisation")
local b8 = nouveauJoueur("Bloc", 9)
b8.pos = Vector(60, 50, 0)
MEDIC.AjouterBlessure(b8, { blessure = "pneumothorax_ouvert", zone = "thorax", cote = "G", mecanisme = "ARME_BLANCHE" })
MEDIC.AjouterBlessure(b8, { blessure = "lesion_rate", zone = "abdomen", cote = "G", mecanisme = "CONTONDANT" })
for ex in pairs(MEDIC.Examens) do examen(soignant, b8, ex) avancer(8) end
verifier(#MEDIC.Etat(b8).constats >= 10, "tous les examens enregistrés (" .. #MEDIC.Etat(b8).constats .. ")")
geste(soignant, b8, "iot") avancer(26)
verifier(not MEDIC.ADispositif(MEDIC.Etat(b8), "iot"), "intubation refusée chez un patient conscient")
geste(soignant, b8, "pansement_3_cotes", "thorax", "G") avancer(9)
verifier(MEDIC.APlaie(MEDIC.Etat(b8), "pneumothorax_simple", true) ~= nil, "plaie soufflante transformée en pneumothorax simple")
geste(soignant, b8, "vio", "jambe", "G") avancer(9)
medoc(soignant, b8, "acide_tranexamique", 1, "IO") avancer(70)
medoc(soignant, b8, "noradrenaline", 2, "IO") avancer(70)
etat(b8, "PSE noradrénaline")
action(soignant, 3, b8, 3, "pse:noradrenaline") avancer(4)
medoc(soignant, b8, "ketamine", 3, "IO") avancer(40)
etat(b8, "induction kétamine")
geste(soignant, b8, "iot") avancer(26)
APPAREILS = { { GetClass = function() return "medic_bloc" end, GetPos = function() return Vector(0, 0, 0) end, IsValid = function() return true end } }
geste(soignant, b8, "bloc") avancer(62)
verifier(not MEDIC.APlaie(MEDIC.Etat(b8), "lesion_rate", true), "lésion de la rate opérée au bloc")
local layers, crs = IM.Compute(b8, "radio", "thorax", 1)
print("    radio thorax : " .. #layers .. " calque(s) — " .. table.concat(crs, " | "))
recv.MEDIC_ImgRequest = recv.MEDIC_ImgRequest
APPAREILS = nil
local k = 0
local args = { MEDIC.Imaging.IndexOf(IM.ExamIds, "echo"), 3, 3, 4, 5 }
net.ReadEntity = function() return b8 end
net.ReadUInt = function() k = k + 1 return args[k] end
recv.MEDIC_ImgRequest(0, soignant) avancer(70)
verifier(MEDIC.Etat(b8).journal[#MEDIC.Etat(b8).journal].t:find("chographie") ~= nil, "eFAST réalisée et notée au journal")
MEDIC.Reinitialiser(b8)
verifier(#MEDIC.Etat(b8).blessures == 0, "réinitialisation")
------------------------------------------------------------------------
print("\n== Scénario 9 : mannequin de test (patient non joueur)")
local m = MEDIC.CreerMannequin(Vector(60, 60, 0), Angle(0, 0, 0), nil)
verifier(MEDIC.EstMannequin(m) and MEDIC.EnVie(m), "mannequin créé et vivant")
MEDIC.SimulerDegats(m, soignant, "balle", 40, "thorax")
MEDIC.SimulerDegats(m, soignant, "explosion", 50, nil)
liste(m)
verifier(#MEDIC.Etat(m).blessures > 0, "les dégâts simulés blessent le mannequin")
avancer(20) etat(m, "mannequin")
geste(soignant, m, "scope") avancer(10)
examen(soignant, m, "circulation") avancer(7)
verifier(#MEDIC.Etat(m).constats > 0, "bilan possible sur le mannequin")
MEDIC.DeclencherACR(m, "ASYSTOLIE")
MEDIC.Etat(m).incompatible = true
avancer(700)
verifier(not MEDIC.EnVie(m), "le mannequin peut mourir")
MEDIC.Reinitialiser(m)
verifier(MEDIC.EnVie(m), "le mannequin peut être réinitialisé")

------------------------------------------------------------------------
print("\n== Scénario 10 : QTE ratés et rythme du massage")
local m2 = MEDIC.CreerMannequin(Vector(60, 70, 0), Angle(0, 0, 0), nil)
QTEAuto = false
geste(soignant, m2, "garrot", "jambe", "G")
local A0 = soignant.MedicAction
verifier(A0 and A0.types == MEDIC.TypesQTE("garrot"), "le garrot démarre une action à QTE (" .. tostring(A0 and A0.types) .. ")")
local function resultat(ok)
  local seq, k = { 1, (soignant.MedicAction and soignant.MedicAction.faites or 0) + 1 }, 0
  net.ReadUInt = function() k = k + 1 return seq[k] end
  net.ReadBool = function() return ok end
  recv.MEDIC_QTE(0, soignant)
end
for _ = 1, 3 do avancer(3) resultat(false) end
verifier(soignant.MedicAction == nil and not MEDIC.ADispositif(MEDIC.Etat(m2), "garrot"), "3 épreuves ratées : le geste échoue")
-- succès trop rapide refusé
geste(soignant, m2, "garrot", "jambe", "G")
local A1 = soignant.MedicAction
now = A1.pret - 2
resultat(true)
verifier(A1.faites == 0, "une réussite envoyée avant l'ouverture de l'épreuve est ignorée")
now = A1.pret + 0.4
resultat(true)
verifier(A1.faites == 1, "une réussite dans les temps est comptée")
action(soignant, 6, m2, 6)
MEDIC.DeclencherACR(m2, "ASYSTOLIE")
geste(soignant, m2, "mce") avancer(1)
QTEAuto = true
avancer(60)
local sBon = MEDIC.Etat(m2).acr.souffrance
QTEAuto = false
avancer(60)
local sMauvais = MEDIC.Etat(m2).acr.souffrance - sBon
verifier(sMauvais > (sBon * 2), string.format("massage sans rythme moins efficace (souffrance %.0f vs %.0f sur 60 s)", sMauvais, sBon))
QTEAuto = true

------------------------------------------------------------------------
print("\n== Scénario 11 : débriefing")
local d1 = MEDIC.CalculerDebrief(b2, "encours")
verifier(d1 and d1.score >= 0 and d1.score <= 100 and #d1.ev > 0, "débriefing calculé (score " .. tostring(d1 and d1.score) .. ", " .. tostring(d1 and #d1.ev) .. " événements)")
for _, l in ipairs(d1 and d1.lignes or {}) do print(string.format("      %+d  %s", l.p, l.txt)) end
local d2 = MEDIC.CalculerDebrief(m2, "encours")
local aMce = false
for _, k in ipairs(d2 and d2.kpis or {}) do if k.k == "db_kpi_mce" and k.v then aMce = true end end
verifier(aMce, "le débriefing d'un arrêt mesure le délai du premier MCE")
------------------------------------------------------------------------
print("\n== Scénario 12 : présets et anglais")
MEDIC.AppliquerReglages(MEDIC.Presets.arcade)
verifier(MEDIC.Config.QTEDifficulte == 0.7 and MEDIC.Config.EchelleSaignement == 0.5, "le préset Arcade s'applique")
MEDIC.AppliquerReglages({ QTEDifficulte = 99, Langue = "xx", QTE = "true" })
verifier(MEDIC.Config.QTEDifficulte == 2.5 and MEDIC.Config.Langue ~= "xx" and MEDIC.Config.QTE == true, "les valeurs hors limites sont corrigées")
MEDIC.AppliquerReglages(MEDIC.Presets.realiste)
MEDIC.Config.Langue = "en"
verifier(MEDIC.LabelPres("adrenaline", 2) == "0.5 mg IM (anaphylaxis)" and MEDIC.L("db_titre") == "Debriefing", "textes anglais des médicaments et de l'interface")
MEDIC.Config.Langue = "fr"
print(string.format("\nVérifications : %d, échecs : %d, erreurs Lua : %d", verifs, echecs, ERREURS or 0))
os.exit((echecs == 0 and (ERREURS or 0) == 0) and 0 or 1)
