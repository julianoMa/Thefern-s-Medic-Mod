--[[---------------------------------------------------------------------------
  Ressenti du blessé : vision, ouïe, battements de cœur, inconscience.
  Tout vient de MEDIC.Moi (état envoyé par le serveur 1x/s).
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local C = MEDIC.Config
local L = MEDIC.L
local FB = MEDIC.FlagBits

local function a(bits, f) return bit.band(bits or 0, FB[f]) ~= 0 end

local lisse = { perte = 0, spo2 = 98, douleur = 0, gcs = 15, halluc = 0 }
local function lisser()
  local M = MEDIC.Moi
  local k = math.min(1, FrameTime() * 1.5)
  for c in pairs(lisse) do lisse[c] = Lerp(k, lisse[c], M[c] or lisse[c]) end
end

hook.Add("RenderScreenspaceEffects", "MEDIC_Victime", function()
  if not C.EffetsEcran then return end
  local ply = LocalPlayer()
  if not IsValid(ply) or not ply:Alive() then return end
  lisser()
  local M = MEDIC.Moi
  local perte, spo2, douleur, gcs = lisse.perte, lisse.spo2, lisse.douleur, lisse.gcs
  local t = CurTime()
  local sat = 1 - math.Clamp((perte - 10) / 40, 0, 0.85) - math.Clamp((90 - spo2) / 40, 0, 0.5)
  local lum = -math.Clamp((perte - 15) / 150, 0, 0.25) - math.Clamp((92 - spo2) / 100, 0, 0.3)
  local tab = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = lum, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = math.max(0.05, sat),
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
  }
  -- douleur : voile rouge au rythme du cœur
  if douleur >= 5 then
    local fc = math.max(M.fc or 80, 40)
    local puls = (math.sin(t * fc / 60 * math.pi * 2) + 1) / 2
    tab["$pp_colour_addr"] = (douleur - 4) / 60 * puls
  end
  -- kétamine : couleurs qui dérivent
  if lisse.halluc > 0.05 then
    local h = lisse.halluc
    tab["$pp_colour_addr"] = tab["$pp_colour_addr"] + math.sin(t * 0.7) * 0.08 * h
    tab["$pp_colour_addg"] = math.sin(t * 0.9 + 2) * 0.08 * h
    tab["$pp_colour_addb"] = math.sin(t * 1.1 + 4) * 0.1 * h
    tab["$pp_colour_colour"] = tab["$pp_colour_colour"] + h
    DrawMotionBlur(0.08, 0.9 * h, 0.01)
    DrawSobel(1 - 0.15 * h)
  end
  DrawColorModify(tab)
  if a(M.bits, "vision_floue") or (gcs < 14 and gcs > 8) then
    DrawToyTown(gcs < 12 and 6 or 3, ScrH())
  end
  if perte > 25 or spo2 < 88 or gcs < 13 then DrawMotionBlur(0.12, 0.6, 0.02) end
end)

-- Tunnel de vision, inconscience
local grad = Material("gui/gradient")
local gradH = Material("gui/gradient_up")
local gradB = Material("gui/gradient_down")
hook.Add("HUDPaint", "MEDIC_VictimeHUD", function()
  if not C.EffetsEcran then return end
  local ply = LocalPlayer()
  if not ply:Alive() then return end
  local M = MEDIC.Moi
  local w, h = ScrW(), ScrH()
  local tunnel = math.Clamp((90 - lisse.spo2) / 25, 0, 1) * 0.9 + math.Clamp((lisse.perte - 25) / 30, 0, 1) * 0.6
  if tunnel > 0.02 then
    local al = math.Clamp(tunnel, 0, 1) * 255
    local bw = w * 0.35 * tunnel
    surface.SetDrawColor(0, 0, 0, al)
    surface.SetMaterial(grad)
    surface.DrawTexturedRect(0, 0, bw, h)
    surface.DrawTexturedRectUV(w - bw, 0, bw, h, 1, 0, 0, 1)
    surface.SetMaterial(gradB) surface.DrawTexturedRect(0, 0, w, h * 0.35 * tunnel)
    surface.SetMaterial(gradH) surface.DrawTexturedRect(0, h - h * 0.35 * tunnel, w, h * 0.35 * tunnel)
  end
  local inconscient = ply:GetNWBool("MedicInconscient")
  if inconscient then
    surface.SetDrawColor(0, 0, 0, 250)
    surface.DrawRect(0, 0, w, h)
    local acr = ply:GetNWBool("MedicACR")
    draw.SimpleText(L(acr and "vic_acr" or "vic_inconscient"), "MedicTitre", w / 2, h / 2 - 20, Color(160, 160, 160), TEXT_ALIGN_CENTER)
    local d = C.DelaiAbandon or 0
    if d > 0 and M.sol and M.sol > 0 then
      local reste = d - (CurTime() - M.sol)
      if reste > 0 then
        draw.SimpleText(L("vic_abandon_dans", math.ceil(reste)), "MedicNormal", w / 2, h / 2 + 20, Color(110, 110, 110), TEXT_ALIGN_CENTER)
      else
        draw.SimpleText(L("vic_abandon"), "MedicNormal", w / 2, h / 2 + 20, Color(200, 120, 120), TEXT_ALIGN_CENTER)
      end
    end
  elseif IsValid(ply:GetNWEntity("MedicRagdoll")) then
    draw.SimpleText(L("vic_au_sol"), "MedicMoyen", w / 2, h - 120, Color(220, 220, 220), TEXT_ALIGN_CENTER)
  end
end)

-- Abandon : touche "utiliser" maintenue (configurable via la commande)
concommand.Add("medic_abandon", function()
  net.Start("MEDIC_Abandon") net.SendToServer()
end)
hook.Add("PlayerBindPress", "MEDIC_Abandon", function(ply, bind, pressed)
  if pressed and string.find(bind, "+jump", 1, true) and ply:GetNWBool("MedicInconscient") then
    local d = C.DelaiAbandon or 0
    local M = MEDIC.Moi
    if d > 0 and M.sol > 0 and CurTime() - M.sol >= d then RunConsoleCommand("medic_abandon") end
    return true
  end
end)

-- Caméra : tremblement de douleur, vue depuis les yeux du ragdoll
hook.Add("CalcView", "MEDIC_Vue", function(ply, pos, ang, fov)
  local rag = ply:GetNWEntity("MedicRagdoll")
  if IsValid(rag) then
    local att = rag:LookupAttachment("eyes")
    if att and att > 0 then
      local A = rag:GetAttachment(att)
      if A then return { origin = A.Pos, angles = A.Ang, fov = fov, drawviewer = false } end
    end
  end
  local M = MEDIC.Moi
  if (M.douleur or 0) >= 6 or (M.halluc or 0) > 0.2 then
    local t = CurTime()
    local k = math.max((M.douleur - 5) * 0.25, M.halluc * 2)
    ang = ang + Angle(math.sin(t * 1.7) * k, math.sin(t * 1.3) * k, math.sin(t * 0.9) * k * 0.5)
    return { origin = pos, angles = ang, fov = fov + (M.halluc or 0) * math.sin(t) * 8 }
  end
end)

-- Sons : cœur, acouphènes, surdité
local prochainBattement = 0
local dspActuel = 0
hook.Add("Think", "MEDIC_VictimeSons", function()
  local ply = LocalPlayer()
  if not IsValid(ply) or not ply:Alive() then return end
  local M = MEDIC.Moi
  local t = CurTime()
  if C.SonsCoeur and (M.fc or 0) > 0 and (M.fc > 115 or M.douleur >= 7 or M.perte > 25 or ply:GetNWBool("MedicInconscient")) and not ply:GetNWBool("MedicACR") then
    if t >= prochainBattement then
      prochainBattement = t + 60 / math.max(M.fc, 30)
      surface.PlaySound("medic/coeur.wav")
    end
  end
  local dsp = 0
  if a(M.bits, "acouphene") or a(M.bits, "sourd") then dsp = 35 end
  if ply:GetNWBool("MedicInconscient") then dsp = 31 end
  if dsp ~= dspActuel then ply:SetDSP(dsp, false) dspActuel = dsp end
end)
