--[[---------------------------------------------------------------------------
  Dégâts -> blessures. Branche le tirage de sh_donnees.lua (MEDIC.RollDamage)
  sur EntityTakeDamage, pour les joueurs et pour leur ragdoll d'inconscient.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config

hook.Add("ScalePlayerDamage", "MEDIC_Hitgroup", function(ply, hg, dmg)
  ply.MedicLastHit = { hg = hg, t = CurTime() }
end)

if C.ChuteRealiste then
  hook.Add("GetFallDamage", "MEDIC_Chute", function(ply, vitesse)
    return math.max(0, (vitesse - 526.5) * 0.225)
  end)
end

local function estSniper(dmg)
  return (DMG_SNIPER and dmg:IsDamageType(DMG_SNIPER)) or dmg:GetDamage() >= (C.SeuilSniper or 80)
end

local function blesser(ply, cible, dmg)
  local montant = dmg:GetDamage()
  if montant < (C.DegatsMin or 0) then return end
  local att = dmg:GetAttacker()
  if IsValid(att) and C.AttaquantsIgnores[att:GetClass()] then return end
  if hook.Run("MEDIC_PeutBlesser", ply, dmg) == false then return end
  local P = MEDIC.Etat(ply)
  if P.mort then return end

  local res = MEDIC.RollDamage(cible, dmg)
  -- côté gauche / droit pour les zones axiales (imagerie, gestes pleuraux)
  local pos = dmg:GetDamagePosition()
  local fiable = pos and not pos:IsZero() and pos:Distance(cible:WorldSpaceCenter()) < 60
  for _, r in ipairs(res) do
    if not r.cote and r.zone ~= "global" then
      if fiable then
        r.cote = (pos - cible:WorldSpaceCenter()):Dot(cible:GetRight()) >= 0 and "D" or "G"
      else
        r.cote = math.random(2) == 1 and "G" or "D"
      end
    end
  end
  local tete = false
  for _, r in ipairs(res) do
    MEDIC.AjouterBlessure(ply, r)
    if r.mecanisme == "BALLE" and r.zone == "tete" then tete = true end
  end
  -- Balle dans la tête : règle configurable
  local regle = C.BalleTeteMortelle
  if tete and (regle == "toutes" or (regle == "sniper" and estSniper(dmg))) and math.random() < (C.BalleTeteChance or 0.9) then
    P.incompatible = true
    MEDIC.AjouterBlessure(ply, { blessure = "lesion_cerebrale_majeure", zone = "tete", mecanisme = "BALLE", degats = montant })
    MEDIC.DeclencherACR(ply, "ASYSTOLIE")
  end
  -- Explosion : acouphènes
  if dmg:IsExplosionDamage() then P.acouphene_t = CurTime() + math.Clamp(montant, 5, 40) end
  hook.Run("MEDIC_Degats", ply, dmg, res)
end

hook.Add("EntityTakeDamage", "MEDIC_Blessures", function(ent, dmg)
  if ent:IsPlayer() then
    if not ent:Alive() then return end
    -- dégâts "de carte" (trigger_hurt, vide) : on laisse GMod tuer
    if dmg:GetDamage() >= 1000 then return end
    blesser(ent, ent, dmg)
    local mult = C.MultDegatsPV or 0
    if mult ~= 1 then dmg:ScaleDamage(mult) end
    return
  end
  -- mannequin de test
  if MEDIC.EstMannequin(ent) then
    if not MEDIC.EnVie(ent) then return end
    if dmg:IsDamageType(DMG_CRUSH) and dmg:GetDamage() < 25 and not ent.MedicDegatForce then return end
    blesser(ent, ent, dmg)
    return
  end
  -- ragdoll d'un joueur inconscient : les dégâts touchent le joueur
  local ply = ent.MedicProprio
  if IsValid(ply) and ply:IsPlayer() and ply:Alive() then
    -- les chocs physiques mous du ragdoll (tomber, glisser) sont ignorés
    if dmg:IsDamageType(DMG_CRUSH) and dmg:GetDamage() < 25 then return end
    blesser(ply, ent, dmg)
  end
end)
