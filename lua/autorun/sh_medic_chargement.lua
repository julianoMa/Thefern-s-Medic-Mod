--[[---------------------------------------------------------------------------
  Thefern's Medic Mod : chargement
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Version = "1.0.0"

local function shared(f) if SERVER then AddCSLuaFile("medic/" .. f) end include("medic/" .. f) end
local function server(f) if SERVER then include("medic/" .. f) end end
local function client(f) if SERVER then AddCSLuaFile("medic/" .. f) else include("medic/" .. f) end end

shared("sh_config.lua")
-- Surcharge locale optionnelle (non écrasée par les mises à jour)
if file.Exists("medic_config_perso.lua", "LUA") then
  if SERVER then AddCSLuaFile("medic_config_perso.lua") end
  include("medic_config_perso.lua")
end

shared("lang/fr.lua")
shared("lang/en.lua")
shared("sh_langue.lua")
shared("sh_donnees.lua")
shared("sh_util.lua")
shared("sh_pharmaco.lua")
shared("sh_rythmes.lua")
shared("sh_qte.lua")
shared("sh_reglages.lua")
shared("sh_imagerie.lua")

server("sv_patient.lua")
server("sv_physio.lua")
server("sv_acr.lua")
server("sv_degats.lua")
server("sv_ragdoll.lua")
server("sv_soins.lua")
server("sv_debrief.lua")
server("sv_reseau.lua")
server("sv_admin.lua")
server("sv_test.lua")
server("sv_reglages.lua")

client("cl_reseau.lua")
client("cl_polices.lua")
client("cl_scope.lua")
client("cl_props.lua")
client("cl_menu.lua")
client("cl_saisie.lua")
client("cl_roue.lua")
client("cl_qte.lua")
client("cl_debrief.lua")
client("cl_victime.lua")
client("cl_hud.lua")
client("cl_test.lua")
client("cl_reglages.lua")

if SERVER then
  -- Ressources : Workshop si l'ID est configuré, sinon téléchargement direct des fichiers
  if MEDIC.Config.WorkshopID then
    resource.AddWorkshop(MEDIC.Config.WorkshopID)
  else
    local function addDir(dir)
      local files, dirs = file.Find(dir .. "/*", "GAME")
      for _, f in ipairs(files or {}) do resource.AddSingleFile(dir .. "/" .. f) end
      for _, d in ipairs(dirs or {}) do addDir(dir .. "/" .. d) end
    end
    addDir("materials/medic")
    addDir("sound/medic")
  end
end

MsgC(Color(220, 40, 40), "[Medic] ", color_white, "Thefern's Medic Mod v" .. MEDIC.Version .. " chargé (" .. (SERVER and "serveur" or "client") .. ")\n")
