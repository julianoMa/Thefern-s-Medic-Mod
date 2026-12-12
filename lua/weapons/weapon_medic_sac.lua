--[[ Sac d'intervention : ouvre la fiche du patient visé (clic gauche) ou sa propre fiche (clic droit). ]]
AddCSLuaFile()

SWEP.PrintName = "Sac d'intervention"
SWEP.Author = "Thefern"
SWEP.Category = "Medic Mod"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Instructions = "Clic gauche : prendre en charge le patient visé. Clic droit : se soigner soi-même."
SWEP.ViewModel = "models/weapons/c_medkit.mdl"
SWEP.WorldModel = "models/weapons/w_medkit.mdl"
SWEP.UseHands = true
SWEP.Slot = 5
SWEP.SlotPos = 1
SWEP.DrawAmmo = false
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize() self:SetHoldType("slam") end

function SWEP:Cible()
  local owner = self:GetOwner()
  local tr = util.TraceLine({ start = owner:GetShootPos(), endpos = owner:GetShootPos() + owner:GetAimVector() * MEDIC.Config.DistanceSoin, filter = owner })
  local e = tr.Entity
  if IsValid(e) and (e:IsPlayer() or IsValid(e:GetNWEntity("MedicProprio"))) then return e end
end

function SWEP:PrimaryAttack()
  self:SetNextPrimaryFire(CurTime() + 0.5)
  if CLIENT and IsFirstTimePredicted() then
    local e = self:Cible()
    if e then MEDIC.OuvrirMenu(e) end
  end
end

function SWEP:SecondaryAttack()
  self:SetNextSecondaryFire(CurTime() + 0.5)
  if CLIENT and IsFirstTimePredicted() then MEDIC.OuvrirMenu(self:GetOwner()) end
end

function SWEP:Reload() end
