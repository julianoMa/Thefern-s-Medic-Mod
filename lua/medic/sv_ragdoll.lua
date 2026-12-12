--[[---------------------------------------------------------------------------
  Patient au sol : ragdoll serveur pendant l'inconscience ou la paralysie.
  Le joueur observe son ragdoll ; ses armes sont rendues au réveil.
  Un soignant peut traîner le patient (transport vers l'hôpital à pied).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config

function MEDIC.PosPatient(ply)
  local corps = MEDIC.CorpsDe(ply)
  if IsValid(corps) then return corps:GetPos() end
  return ply:GetPos()
end

function MEDIC.MettreAuSol(ply)
  if IsValid(ply.MedicRag) or not ply:Alive() or ply:InVehicle() then return end
  local rag = ents.Create("prop_ragdoll")
  if not IsValid(rag) then return end
  rag:SetModel(ply:GetModel())
  rag:SetPos(ply:GetPos())
  rag:SetAngles(Angle(0, ply:EyeAngles().y, 0))
  rag:SetSkin(ply:GetSkin())
  for i = 0, ply:GetNumBodyGroups() - 1 do rag:SetBodygroup(i, ply:GetBodygroup(i)) end
  rag:SetColor(ply:GetColor())
  rag:Spawn()
  rag:Activate()
  rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)
  -- pose initiale = pose du joueur
  local vel = ply:GetVelocity()
  for i = 0, rag:GetPhysicsObjectCount() - 1 do
    local phys = rag:GetPhysicsObjectNum(i)
    local bone = rag:TranslatePhysBoneToBone(i)
    local pos, ang = ply:GetBonePosition(bone)
    if IsValid(phys) and pos then
      phys:SetPos(pos)
      phys:SetAngles(ang)
      phys:SetVelocity(vel)
    end
  end
  rag.MedicProprio = ply
  rag:SetNWEntity("MedicProprio", ply)
  ply.MedicRag = rag
  ply:SetNWEntity("MedicRagdoll", rag)

  -- armes
  local armes = {}
  for _, w in ipairs(ply:GetWeapons()) do armes[#armes + 1] = w:GetClass() end
  local active = IsValid(ply:GetActiveWeapon()) and ply:GetActiveWeapon():GetClass() or nil
  ply.MedicArmes = { liste = armes, active = active }
  ply:StripWeapons()
  ply:Spectate(OBS_MODE_CHASE)
  ply:SpectateEntity(rag)
  ply.MedicSolDepuis = CurTime()
  hook.Run("MEDIC_AuSol", ply, rag)
end

function MEDIC.Relever(ply, sansSpawn)
  local rag = ply.MedicRag
  if not IsValid(rag) then ply.MedicRag = nil return end
  local pos = rag:GetPos()
  local P = ply.Medic
  if P then P.transport = nil end
  ply.MedicRag = nil
  ply:SetNWEntity("MedicRagdoll", NULL)
  ply:UnSpectate()
  if not sansSpawn then
    -- Spawn rend au joueur un état jouable ; le drapeau empêche la remise à zéro médicale
    local hp = ply:Health()
    ply.MedicRelevage = true
    ply:Spawn()
    ply.MedicRelevage = nil
    ply:SetHealth(hp)
    -- position libre au-dessus du ragdoll
    local tr = util.TraceHull({ start = pos + Vector(0, 0, 40), endpos = pos, mins = Vector(-16, -16, 0),
      maxs = Vector(16, 16, 72), filter = { ply, rag } })
    ply:SetPos(tr.HitPos)
    ply:StripWeapons()
    local A = ply.MedicArmes
    if A then
      for _, cls in ipairs(A.liste) do ply:Give(cls) end
      if A.active then ply:SelectWeapon(A.active) end
    end
  end
  ply.MedicArmes = nil
  rag:Remove()
  hook.Run("MEDIC_Releve", ply)
end

---------------------------------------------------------------------------
-- Transport : le soignant traîne le patient par les épaules
---------------------------------------------------------------------------
function MEDIC.BasculerTransport(patient, soignant)
  local P = MEDIC.Etat(patient)
  if P.transport == soignant then P.transport = nil
  elseif IsValid(MEDIC.CorpsDe(patient)) then P.transport = soignant end
  MEDIC.Modifie(P)
end

hook.Add("Think", "MEDIC_Transport", function()
  for _, ply in ipairs(MEDIC.Patients()) do
    local P = ply.Medic
    local s = P and P.transport
    if s then
      local rag = MEDIC.CorpsDe(ply)
      if not IsValid(s) or not s:Alive() or not IsValid(rag) or s:GetPos():Distance(rag:GetPos()) > 250 then
        P.transport = nil
        MEDIC.Modifie(P)
      else
        local cible = s:GetPos() - s:GetForward() * 45 + Vector(0, 0, 30)
        local bone = rag:LookupBone("ValveBiped.Bip01_Spine2")
        local physId = bone and rag:TranslateBoneToPhysBone(bone) or 1
        local phys = rag:GetPhysicsObjectNum(physId)
        if IsValid(phys) then
          local v = (cible - phys:GetPos()) * 8
          phys:SetVelocity(v)
          phys:Wake()
        end
      end
    end
  end
end)

---------------------------------------------------------------------------
-- Abandon (réapparition) après un délai d'inconscience
---------------------------------------------------------------------------
util.AddNetworkString("MEDIC_Abandon")
net.Receive("MEDIC_Abandon", function(_, ply)
  local d = C.DelaiAbandon or 0
  if d <= 0 or not IsValid(ply.MedicRag) then return end
  if CurTime() - (ply.MedicSolDepuis or CurTime()) < d then return end
  if not ply:GetNWBool("MedicInconscient") then return end
  MEDIC.Journal(ply, MEDIC.L("j_abandon"))
  MEDIC.Deces(ply, "abandon")
end)

-- Pas de suicide pour fuir la scène si le serveur le souhaite : le hook reste à la main de l'admin
hook.Add("CanPlayerSuicide", "MEDIC_Suicide", function(ply)
  if IsValid(ply.MedicRag) and hook.Run("MEDIC_PeutSuicideAuSol", ply) == false then return false end
end)

hook.Add("PlayerUse", "MEDIC_UseAuSol", function(ply) if IsValid(ply.MedicRag) then return false end end)
