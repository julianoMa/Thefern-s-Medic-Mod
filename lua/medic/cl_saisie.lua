--[[---------------------------------------------------------------------------
  Saisie : pendant la roue des gestes, un QTE ou un geste continu, la vue est
  verrouillée sur le patient et la souris déplace un viseur virtuel.
  Le soignant s'accroupit pendant les gestes (animation visible des autres).
  Les clics sont distribués à la roue, au QTE ou au rythme.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}

local S = { x = 0, y = 0, limX = 260, limY = 260, g = false, d = false }
MEDIC.Saisie = S

-- Qui capture la souris : "roue", "qte", "rythme" ou nil
function MEDIC.Capture()
  if MEDIC.RoueOuverte and MEDIC.RoueOuverte() then return "roue" end
  if MEDIC.QTEActif and MEDIC.QTEActif() then return "qte" end
  if MEDIC.RythmeActif and MEDIC.RythmeActif() then return "rythme" end
end

function MEDIC.RecentrerSouris(limX, limY)
  S.x, S.y = 0, 0
  S.limX, S.limY = limX or 260, limY or 260
end

local function bloque() return vgui.CursorVisible() or gui.IsGameUIVisible() end

hook.Add("CreateMove", "MEDIC_Saisie", function(cmd)
  local qui = MEDIC.Capture()
  if not qui then S.verrou = nil return end
  if not S.verrou then S.verrou = cmd:GetViewAngles() end
  if not bloque() then
    local k = (MEDIC.Config.SensibiliteSouris or 1) * 0.55
    S.x = math.Clamp(S.x + cmd:GetMouseX() * k, -S.limX, S.limX)
    S.y = math.Clamp(S.y + cmd:GetMouseY() * k, -S.limY, S.limY)
  end
  cmd:SetViewAngles(S.verrou)
  cmd:ClearMovement()
  cmd:SetButtons(qui ~= "roue" and IN_DUCK or 0)
end)

hook.Add("Think", "MEDIC_Saisie", function()
  local qui = MEDIC.Capture()
  local g, d = input.IsMouseDown(MOUSE_LEFT), input.IsMouseDown(MOUSE_RIGHT)
  -- changement de mode : on repart de l'état actuel des boutons (pas de clic fantôme)
  if qui ~= S.qui or bloque() then
    S.qui, S.g, S.d = qui, g, d
    if qui == "roue" and gui.IsGameUIVisible() and MEDIC.FermerRoue then MEDIC.FermerRoue() end
    return
  end
  if qui then
    if g ~= S.g then
      S.g = g
      if qui == "roue" then MEDIC.RoueClic(MOUSE_LEFT, g)
      elseif qui == "qte" then MEDIC.QTEClic(MOUSE_LEFT, g)
      else MEDIC.RythmeClic(MOUSE_LEFT, g) end
    end
    if d ~= S.d then
      S.d = d
      if d then
        if qui == "roue" then MEDIC.RoueClic(MOUSE_RIGHT, true)
        elseif qui == "qte" then MEDIC.QTEClic(MOUSE_RIGHT, true)
        else MEDIC.RythmeClic(MOUSE_RIGHT, true) end
      end
    end
  end
end)

local BLOQUES = { "+attack", "+reload", "+jump", "+duck", "+use", "invnext", "invprev", "+menu", "+zoom" }

hook.Add("PlayerBindPress", "MEDIC_Saisie", function(ply, bind, pressed)
  if not pressed then return end
  local qui = MEDIC.Capture()
  if qui then
    local n = bind:match("^slot(%d)$")
    if n then
      if qui == "roue" then MEDIC.RoueChoisir(tonumber(n)) end
      return true
    end
    for _, b in ipairs(BLOQUES) do if bind:find(b, 1, true) then return true end end
    return
  end
  -- sac / DAE en main : clic gauche = gestes de la zone visée, clic droit = menu du patient, R = dossier
  local w = ply:GetActiveWeapon()
  if not IsValid(w) or not MEDIC.Config.CapacitesArmes[w:GetClass()] or vgui.CursorVisible() then return end
  if bind:find("+attack2", 1, true) then MEDIC.OuvrirRouePatient() return true end
  if bind:find("+attack", 1, true) then MEDIC.OuvrirRoueZone() return true end
  if bind:find("+reload", 1, true) then MEDIC.OuvrirDossierVise() return true end
end)
