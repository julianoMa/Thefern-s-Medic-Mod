--[[---------------------------------------------------------------------------
  Réseau (client)
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Moi = MEDIC.Moi or { gcs = 15, spo2 = 98, douleur = 0, perte = 0, bits = 0, halluc = 0, fc = 75, sol = 0 }
MEDIC.Scope = MEDIC.Scope or {}
MEDIC.Notifs = MEDIC.Notifs or {}

net.Receive("MEDIC_Victime", function()
  local M = MEDIC.Moi
  M.gcs = net.ReadUInt(4)
  M.spo2 = net.ReadUInt(7)
  M.douleur = net.ReadUInt(4)
  M.perte = net.ReadUInt(7)
  M.bits = net.ReadUInt(16)
  M.halluc = net.ReadUInt(6) / 63
  M.fc = net.ReadUInt(8)
  M.sol = net.ReadFloat()
end)

net.Receive("MEDIC_Fiche", function()
  local ent = net.ReadEntity()
  local n = net.ReadUInt(16)
  if not IsValid(ent) or n == 0 then
    MEDIC.Fiche, MEDIC.FichePatient = nil, nil
    if IsValid(MEDIC.Menu) then MEDIC.Menu:Remove() end
    return
  end
  local data = net.ReadData(n)
  local json = util.Decompress(data)
  local t = json and util.JSONToTable(json)
  if not t then return end
  MEDIC.Fiche, MEDIC.FichePatient = t, ent
  hook.Run("MEDIC_FicheMAJ", ent, t)
end)

net.Receive("MEDIC_Scope", function()
  local ent = net.ReadEntity()
  if not IsValid(ent) then return end
  local S = MEDIC.Scope[ent] or {}
  S.scope, S.elec, S.capno, S.temp = net.ReadBool(), net.ReadBool(), net.ReadBool(), net.ReadBool()
  S.rythme = MEDIC.RythmeIds[net.ReadUInt(4)] or "RS"
  S.fc = net.ReadUInt(9)
  local sp = net.ReadUInt(7)
  S.spo2 = sp ~= 127 and sp or nil
  S.perf = net.ReadUInt(4) / 15
  S.fr = net.ReadUInt(6)
  S.etco2 = net.ReadUInt(7)
  S.t = net.ReadUInt(9) / 10
  S.mce = net.ReadBool()
  S.ventile = net.ReadBool()
  S.recu = CurTime()
  MEDIC.Scope[ent] = S
end)

local function notifier(txt, couleur)
  table.insert(MEDIC.Notifs, { t = CurTime(), txt = txt, c = couleur })
  while #MEDIC.Notifs > 6 do table.remove(MEDIC.Notifs, 1) end
end
MEDIC.Notifier = notifier

net.Receive("MEDIC_Message", function() notifier(net.ReadString(), Color(255, 210, 80)) end)
net.Receive("MEDIC_Ressenti", function() notifier(net.ReadString(), Color(255, 110, 110)) end)

-- Envoi d'une action au serveur
function MEDIC.Action(typ, patient, ecrire)
  net.Start("MEDIC_Action")
  net.WriteUInt(typ, 4)
  net.WriteEntity(patient)
  if ecrire then ecrire() end
  net.SendToServer()
end
MEDIC.ACT = { GESTE = 1, MEDOC = 2, RETIRER = 3, EXAMEN = 4, DEFIB = 5, STOP = 6, PNI = 7, TRANSPORT = 8, PNI_AUTO = 9 }

function MEDIC.Ouvrir(ent)
  net.Start("MEDIC_Ouvrir")
  net.WriteEntity(ent or NULL)
  net.SendToServer()
end

net.Receive("MEDIC_OuvrirFiche", function()
  local e = net.ReadEntity()
  if IsValid(e) and MEDIC.OuvrirMenu then MEDIC.OuvrirMenu(e) end
end)

-- Ouvre la fiche du patient visé (ou la sienne) sans passer par le clic : "medic_fiche"
-- Exemple de touche : bind f "medic_fiche"
concommand.Add("medic_fiche", function()
  local ply = LocalPlayer()
  local tr = util.TraceLine({ start = ply:GetShootPos(), endpos = ply:GetShootPos() + ply:GetAimVector() * (MEDIC.Config.DistanceSoin + 40), filter = ply })
  local p = MEDIC.PatientDe(tr.Entity)
  MEDIC.OuvrirMenu(IsValid(p) and tr.Entity or ply)
end)
