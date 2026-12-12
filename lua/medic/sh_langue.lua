--[[---------------------------------------------------------------------------
  Langues. Les fichiers lang/*.lua remplissent MEDIC.Langues[code].
  MEDIC.L("cle", ...) renvoie le texte traduit (string.format si arguments).
  Les données médicales (noms des blessures, traitements, médicaments) ont
  une traduction anglaise ; les signes cliniques et comptes rendus d'imagerie
  restent en français tant qu'ils ne sont pas traduits dans lang/en.lua (tables
  signes / cr), ce qui permet de compléter la traduction sans toucher au moteur.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Langues = MEDIC.Langues or {}

local function langue()
  local l = MEDIC.Config.Langue or "fr"
  return MEDIC.Langues[l] or MEDIC.Langues.fr
end

function MEDIC.L(cle, ...)
  local L = langue()
  local s = (L.ui and L.ui[cle]) or (MEDIC.Langues.fr.ui[cle]) or cle
  if select("#", ...) > 0 then
    local ok, r = pcall(string.format, s, ...)
    if ok then return r end
  end
  return s
end

-- Nom traduit d'une blessure / complication
function MEDIC.NomBlessure(id)
  local L = langue()
  if L.blessures and L.blessures[id] then return L.blessures[id] end
  local b = MEDIC.Data.blessures[id]
  return b and b.nom or id
end

-- Nom traduit d'un traitement (geste ou médicament)
function MEDIC.NomTraitement(id)
  local L = langue()
  if L.traitements and L.traitements[id] then return L.traitements[id] end
  local t = MEDIC.Data.traitements[id]
  if t then return t.nom end
  local extra = MEDIC.Langues.fr.traitements_extra
  return (L.traitements_extra and L.traitements_extra[id]) or (extra and extra[id]) or id
end

-- Signe clinique traduit (clé = texte français)
function MEDIC.Signe(txt)
  local L = langue()
  return (L.signes and L.signes[txt]) or txt
end

-- Compte rendu d'imagerie traduit (clé = texte français)
function MEDIC.CR(txt)
  local L = langue()
  return (L.cr and L.cr[txt]) or txt
end

function MEDIC.NomZone(zone, cote)
  local s = MEDIC.L("zone_" .. tostring(zone))
  if cote == "G" then s = s .. " " .. MEDIC.L("cote_G") elseif cote == "D" then s = s .. " " .. MEDIC.L("cote_D") end
  return s
end

-- Médicaments : textes traduits (repli sur le français des données)
local function pharma(id)
  local L = langue()
  return L.pharma and L.pharma[id]
end
function MEDIC.LabelPres(id, i)
  local T = pharma(id)
  if T and T.p and T.p[i] then return T.p[i] end
  local M = MEDIC.Pharmaco and MEDIC.Pharmaco[id]
  return M and M.presentations[i] and M.presentations[i].label or id
end
function MEDIC.IndicMedoc(id)
  local T = pharma(id)
  if T and T.indic then return T.indic end
  local M = MEDIC.Pharmaco and MEDIC.Pharmaco[id]
  return M and M.indic or ""
end
function MEDIC.CIMedoc(id)
  local T = pharma(id)
  if T and T.ci then return T.ci end
  local M = MEDIC.Pharmaco and MEDIC.Pharmaco[id]
  return M and M.ci
end
