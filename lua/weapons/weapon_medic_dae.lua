--[[ Défibrillateur (DAE) : DAE grand public : électrodes, analyse, choc, massage. ]]
AddCSLuaFile()

SWEP.PrintName = "Défibrillateur (DAE)"
SWEP.Author = "Thefern"
SWEP.Category = "Medic Mod"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Instructions = "Viser le patient. Clic gauche : gestes sur la zone. Clic droit : menu du patient (électrodes, analyse, choc). R : dossier."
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
  if IsValid(MEDIC.PatientDe(e)) then return e end
end

-- En solo, PrimaryAttack n'est appelé que côté serveur : c'est le serveur qui demande au client d'ouvrir la fiche
function SWEP:PrimaryAttack()
  self:SetNextPrimaryFire(CurTime() + 0.5)
  if SERVER then
    local e = self:Cible()
    if e then MEDIC.DemanderFiche(self:GetOwner(), e) end
  end
end

function SWEP:SecondaryAttack() end

function SWEP:Reload() end
