--[[ Réglages en jeu : chargement, sauvegarde, réception des modifications des admins. ]]
MEDIC = MEDIC or {}
util.AddNetworkString("MEDIC_Reglages")

local FICHIER = "medic/config.json"

local function envoyer(cible)
  net.Start("MEDIC_Reglages")
  net.WriteString(util.TableToJSON(MEDIC.ExporterReglages()))
  if cible then net.Send(cible) else net.Broadcast() end
end

local function sauver()
  if not file.IsDir("medic", "DATA") then file.CreateDir("medic") end
  file.Write(FICHIER, util.TableToJSON(MEDIC.ExporterReglages(), true))
end

-- Au démarrage : valeurs enregistrées par les admins (elles priment sur le fichier Lua)
if file.Exists(FICHIER, "DATA") then
  local t = util.JSONToTable(file.Read(FICHIER, "DATA") or "")
  if t then MEDIC.AppliquerReglages(t) end
end

hook.Add("PlayerInitialSpawn", "MEDIC_Reglages", function(ply) timer.Simple(2, function() if IsValid(ply) then envoyer(ply) end end) end)

net.Receive("MEDIC_Reglages", function(_, ply)
  if not MEDIC.EstAdmin(ply) then return end
  local mode = net.ReadUInt(2)
  if mode == 1 then
    local t = util.JSONToTable(net.ReadString())
    if not t then return end
    MEDIC.AppliquerReglages(t)
  elseif mode == 2 then
    local p = MEDIC.Presets[net.ReadString()]
    if not p then return end
    MEDIC.AppliquerReglages(p)
  end
  sauver()
  envoyer()
  MEDIC.Message(ply, "rg_enregistre")
end)
