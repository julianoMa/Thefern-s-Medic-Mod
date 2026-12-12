--[[ Mannequin médical de test : apparaît au sol, se soigne et se blesse comme un joueur. ]]
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Mannequin de test"
ENT.Author = "Thefern"
ENT.Category = "Medic Mod"
ENT.Spawnable = true
ENT.AdminOnly = true

if SERVER then
  function ENT:SpawnFunction(ply, tr)
    if not tr.Hit then return end
    return MEDIC.CreerMannequin(tr.HitPos, Angle(0, ply:EyeAngles().y + 180, 0), nil)
  end
  function ENT:Initialize() self:Remove() end
end
