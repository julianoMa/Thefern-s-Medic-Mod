--[[ Défibrillateur (DAE) : DAE grand public : électrodes, analyse, choc, massage. ]]
AddCSLuaFile()

SWEP.PrintName = "Défibrillateur (DAE)"
SWEP.Author = "Thefern"
SWEP.Category = "Medic Mod"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Instructions = "Clic gauche : prendre en charge le patient visé. Analyse automatique, massage, ventilation."
SWEP.ViewModel = "models/weapons/c_medkit.mdl"
SWEP.WorldModel = "models/weapons/w_medkit.mdl"
SWEP.UseHands = true
SWEP.Slot = 5
SWEP.SlotPos = 2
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

function SWEP:SecondaryAttack() end

function SWEP:Reload() end
