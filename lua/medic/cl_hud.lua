--[[---------------------------------------------------------------------------
  HUD : barre de progression des gestes, notifications, scope épinglé,
  aide de visée avec le sac médical.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local L = MEDIC.L

hook.Add("HUDPaint", "MEDIC_HUD", function()
  local ply = LocalPlayer()
  if not IsValid(ply) then return end
  local w, h = ScrW(), ScrH()
  local now = CurTime()

  -- action en cours
  local fin = ply:GetNWFloat("MedicActFin", 0)
  if fin > now then
    local debut = ply:GetNWFloat("MedicActDebut", now)
    local f = math.Clamp((now - debut) / math.max(fin - debut, 0.01), 0, 1)
    local bw, bh = 360, 26
    local x, y = (w - bw) / 2, h * 0.72
    draw.RoundedBox(4, x - 2, y - 2, bw + 4, bh + 4, Color(0, 0, 0, 200))
    draw.RoundedBox(4, x, y, bw * f, bh, Color(70, 170, 255))
    draw.SimpleText(ply:GetNWString("MedicActNom", ""), "MedicNormal", w / 2, y + bh / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
  end

  -- notifications
  local y = h * 0.25
  for i = #MEDIC.Notifs, 1, -1 do
    local n = MEDIC.Notifs[i]
    local age = now - n.t
    if age > 7 then table.remove(MEDIC.Notifs, i)
    else
      local a = math.Clamp((7 - age) * 255, 0, 255)
      surface.SetFont("MedicNormal")
      local tw = surface.GetTextSize(n.txt)
      draw.RoundedBox(4, w - tw - 34, y - 4, tw + 20, 28, Color(0, 0, 0, a * 0.7))
      draw.SimpleText(n.txt, "MedicNormal", w - 24, y, ColorAlpha(n.c, a), TEXT_ALIGN_RIGHT)
      y = y + 32
    end
  end

  -- scope épinglé (petit format)
  local p = MEDIC.Epingle
  if IsValid(p) and not IsValid(MEDIC.Menu) then
    local S = MEDIC.Scope[p]
    if S and now - (S.recu or 0) < 3 then
      local x0, y0 = 20, h * 0.4
      draw.RoundedBox(6, x0, y0, 230, 150, Color(5, 8, 10, 220))
      draw.SimpleText(p:Nick(), "MedicPetit", x0 + 8, y0 + 4, Color(200, 200, 200))
      local fcTxt = (S.rythme == "FV" or S.rythme == "ASYSTOLIE") and "---" or tostring(S.fc)
      draw.SimpleText(L("sc_fc") .. " " .. fcTxt, "MedicMoyen", x0 + 8, y0 + 24, Color(60, 255, 90))
      draw.SimpleText("SpO2 " .. (S.scope and (S.spo2 or "?") or "-"), "MedicMoyen", x0 + 8, y0 + 50, Color(60, 220, 255))
      local pni = MEDIC.Fiche and MEDIC.Fiche.pni
      draw.SimpleText(L("sc_pni") .. " " .. ((pni and pni.tas) and (pni.tas .. "/" .. pni.tad) or "-/-"), "MedicMoyen", x0 + 8, y0 + 76, Color(255, 120, 120))
      draw.SimpleText(L("sc_fr") .. " " .. S.fr .. (S.capno and ("   EtCO2 " .. S.etco2) or ""), "MedicMoyen", x0 + 8, y0 + 102, Color(255, 230, 60))
      if S.rythme == "FV" or S.rythme == "TVSP" or S.rythme == "ASYSTOLIE" then
        draw.SimpleText(L("al_" .. (S.rythme == "TVSP" and "tv" or S.rythme == "FV" and "fv" or "asystolie")), "MedicMoyen", x0 + 120, y0 + 24, Color(255, 40, 40))
      end
    end
  end

  -- aide de visée
  local wep = ply:GetActiveWeapon()
  if IsValid(wep) and MEDIC.Config.CapacitesArmes[wep:GetClass()] and not IsValid(MEDIC.Menu) then
    local tr = ply:GetEyeTrace()
    local e = tr.Entity
    if IsValid(e) and (e:IsPlayer() or IsValid(e:GetNWEntity("MedicProprio"))) and tr.HitPos:Distance(ply:GetShootPos()) < MEDIC.Config.DistanceSoin then
      local nom = e:IsPlayer() and e:Nick() or e:GetNWEntity("MedicProprio"):Nick()
      draw.SimpleText(L("aide_prendre", nom), "MedicNormal", w / 2, h / 2 + 30, Color(255, 255, 255, 220), TEXT_ALIGN_CENTER)
    end
  end
end)
