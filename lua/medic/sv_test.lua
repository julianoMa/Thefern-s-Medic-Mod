--[[---------------------------------------------------------------------------
  Outils de test en jeu (admins) : mannequins-patients, blessures à la carte,
  dégâts simulés, arrêts cardiaques. Ouvrir le menu : commande "medic_test" ou
  menu Q > Utilitaires > Medic Mod > Banc de test.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config

util.AddNetworkString("MEDIC_Test")

local nMannequin = 0
function MEDIC.CreerMannequin(pos, ang, createur)
  local rag = ents.Create("prop_ragdoll")
  if not IsValid(rag) then return end
  local mdl = C.ModeleMannequin or "models/player/group01/male_07.mdl"
  if not util.IsValidModel(mdl) then mdl = "models/player/kleiner.mdl" end
  rag:SetModel(mdl)
  rag:SetPos(pos + Vector(0, 0, 12))
  rag:SetAngles(ang or Angle(0, 0, 0))
  rag:Spawn()
  rag:Activate()
  nMannequin = nMannequin + 1
  rag:SetNWBool("MedicMannequin", true)
  rag:SetNWString("MedicNom", MEDIC.L("mannequin_nom", nMannequin))
  rag.Medic = MEDIC.NouvelEtat()
  table.insert(MEDIC.Mannequins, rag)
  if IsValid(createur) then
    undo.Create("Mannequin médical")
    undo.AddEntity(rag)
    undo.SetPlayer(createur)
    undo.Finish()
    createur:AddCleanup("ragdolls", rag)
  end
  return rag
end

-- Os visés pour une zone (simulation de dégât localisé)
local OS = {
  tete = "ValveBiped.Bip01_Head1", cou = "ValveBiped.Bip01_Neck1", thorax = "ValveBiped.Bip01_Spine2",
  abdomen = "ValveBiped.Bip01_Spine1", bassin = "ValveBiped.Bip01_Pelvis",
  brasG = "ValveBiped.Bip01_L_UpperArm", brasD = "ValveBiped.Bip01_R_UpperArm",
  jambeG = "ValveBiped.Bip01_L_Thigh", jambeD = "ValveBiped.Bip01_R_Thigh",
}
local HG = { tete = 1, cou = 1, thorax = 2, abdomen = 3, bassin = 3, brasG = 4, brasD = 5, jambeG = 6, jambeD = 7 }
MEDIC.TypesDegatsTest = {
  balle = DMG_BULLET, sniper = bit.bor(DMG_BULLET, DMG_SNIPER), chevrotine = bit.bor(DMG_BULLET, DMG_BUCKSHOT),
  arme_blanche = DMG_SLASH, contondant = DMG_CLUB, chute = DMG_FALL, explosion = DMG_BLAST, brulure = DMG_BURN,
  electrique = DMG_SHOCK, noyade = DMG_DROWN, toxique = DMG_POISON, neurotoxique = DMG_NERVEGAS,
  chimique = DMG_ACID, ecrasement = DMG_CRUSH, vehicule = DMG_VEHICLE, radiation = DMG_RADIATION,
}

function MEDIC.SimulerDegats(cible, attaquant, typ, montant, zone)
  local corps = MEDIC.CorpsDe(cible) or cible
  local d = DamageInfo()
  d:SetDamage(montant)
  d:SetDamageType(MEDIC.TypesDegatsTest[typ] or DMG_GENERIC)
  d:SetAttacker(IsValid(attaquant) and attaquant or game.GetWorld())
  d:SetInflictor(IsValid(attaquant) and attaquant or game.GetWorld())
  local pos = corps:WorldSpaceCenter()
  if zone and OS[zone] then
    local b = corps:LookupBone(OS[zone])
    if b then pos = corps:GetBonePosition(b) or pos end
    corps.MedicLastHit = { hg = HG[zone], t = CurTime() }
    if corps ~= cible then cible.MedicLastHit = corps.MedicLastHit end
  end
  d:SetDamagePosition(pos)
  d:SetDamageForce(Vector(0, 0, 1))
  corps.MedicDegatForce = true
  corps:TakeDamageInfo(d)
  corps.MedicDegatForce = nil
end

local function cible(ply, ent)
  local p = MEDIC.PatientDe(ent)
  if IsValid(p) then return p end
  return ply
end

-- Messages : 1 mannequin, 2 blessure, 3 dégât, 4 ACR, 5 soigner, 6 état, 7 supprimer les mannequins
net.Receive("MEDIC_Test", function(_, ply)
  if not MEDIC.EstAdmin(ply) then return end
  local op = net.ReadUInt(4)
  local ent = net.ReadEntity()
  if op == 1 then
    local tr = ply:GetEyeTrace()
    local pos = tr.HitPos
    if pos:Distance(ply:GetPos()) > 300 then pos = ply:GetPos() + ply:GetForward() * 80 end
    MEDIC.CreerMannequin(pos, Angle(0, ply:EyeAngles().y + 180, 0), ply)
    return
  elseif op == 7 then
    for _, m in ipairs(MEDIC.Mannequins) do if IsValid(m) then m:Remove() end end
    MEDIC.Mannequins = {}
    return
  end
  local p = cible(ply, ent)
  if not MEDIC.EnVie(p) then return end
  if op == 2 then
    local id, zone, cote = net.ReadString(), net.ReadString(), net.ReadString()
    if not MEDIC.Data.blessures[id] then return end
    if cote ~= "G" and cote ~= "D" then cote = nil end
    MEDIC.AjouterBlessure(p, { blessure = id, zone = zone ~= "" and zone or "global", cote = cote, mecanisme = "CONTONDANT", degats = 30 })
    MEDIC.Message(ply, "test_ok_blessure", MEDIC.NomBlessure(id), MEDIC.Nom(p))
  elseif op == 3 then
    local typ, montant, zone = net.ReadString(), net.ReadUInt(10), net.ReadString()
    MEDIC.SimulerDegats(p, ply, typ, math.Clamp(montant, 1, 999), zone ~= "" and zone or nil)
    MEDIC.Message(ply, "test_ok_degat", MEDIC.Nom(p))
  elseif op == 4 then
    local r = net.ReadString()
    if MEDIC.Rythmes[r] then MEDIC.DeclencherACR(p, r) end
  elseif op == 5 then
    MEDIC.Reinitialiser(p)
    if p:IsPlayer() then p:SetHealth(p:GetMaxHealth()) end
    MEDIC.Message(ply, "test_ok_soin", MEDIC.Nom(p))
  elseif op == 6 then
    ply:ConCommand("medic_etat \"" .. MEDIC.Nom(p) .. "\"")
  end
end)
