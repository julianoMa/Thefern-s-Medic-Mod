--[[ Base des appareils d'hôpital : radio, scanner, IRM, bloc opératoire.
     Utiliser (E) ouvre la liste des patients à portée de l'appareil. ]]
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Appareil médical"
ENT.Author = "Thefern"
ENT.Category = "Medic Mod"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.Examen = "radio"

if SERVER then
  AddCSLuaFile()
  util.AddNetworkString("MEDIC_Appareil")

  function ENT:Initialize()
    local mdl = MEDIC.Config.Modeles[self:GetClass()] or "models/props_junk/wood_crate001a.mdl"
    if not util.IsValidModel(mdl) then mdl = "models/props_junk/wood_crate001a.mdl" end
    self:SetModel(mdl)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then phys:EnableMotion(false) end
  end

  function ENT:Use(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local patients, vus = {}, {}
    for _, e in ipairs(ents.FindInSphere(self:GetPos(), MEDIC.Config.DistanceAppareil)) do
      local p = MEDIC.PatientDe(e)
      if IsValid(p) and p:Alive() and not vus[p] then vus[p] = true patients[#patients + 1] = p end
    end
    net.Start("MEDIC_Appareil")
    net.WriteEntity(self)
    net.WriteString(self.Examen)
    net.WriteUInt(math.min(#patients, 31), 5)
    for i = 1, math.min(#patients, 31) do net.WriteEntity(patients[i]) end
    net.Send(ply)
  end
else
  function ENT:Draw()
    self:DrawModel()
    if LocalPlayer():GetPos():DistToSqr(self:GetPos()) > 400 * 400 then return end
    local ang = LocalPlayer():EyeAngles()
    ang:RotateAroundAxis(ang:Forward(), 90)
    ang:RotateAroundAxis(ang:Right(), 90)
    local pos = self:GetPos() + Vector(0, 0, self:OBBMaxs().z + 12)
    cam.Start3D2D(pos, Angle(0, ang.y, 90), 0.1)
      draw.SimpleTextOutlined(self.PrintName, "MedicTitre", 0, 0, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
      draw.SimpleTextOutlined(MEDIC.L("app_utiliser"), "MedicNormal", 0, 30, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
    cam.End3D2D()
  end
end
