--[[---------------------------------------------------------------------------
  Commandes d'administration (console). Réservées à MEDIC.Config.GroupesAdmin.
    medic_soigner [joueur]                     soin complet
    medic_blesser <blessure> [zone] [G|D] [joueur]
    medic_acr <FV|TVSP|AESP|ASYSTOLIE> [joueur]
    medic_etat [joueur]                        état interne (debug) dans la console
    medic_blessures                            liste des identifiants
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}

local function cible(ply, nom)
  if not nom or nom == "" then return IsValid(ply) and (ply:GetEyeTrace().Entity:IsPlayer() and ply:GetEyeTrace().Entity or MEDIC.PatientDe(ply:GetEyeTrace().Entity) or ply) end
  nom = string.lower(nom)
  for _, p in ipairs(player.GetAll()) do
    if string.find(string.lower(p:Nick()), nom, 1, true) then return p end
  end
end

local function rep(ply, txt)
  if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, txt) else print(txt) end
end

local function cmd(nom, fn)
  concommand.Add(nom, function(ply, _, args)
    if not MEDIC.EstAdmin(ply) then return end
    fn(ply, args)
  end)
end

cmd("medic_soigner", function(ply, args)
  local p = cible(ply, args[1])
  if not IsValid(p) then return rep(ply, "Joueur introuvable") end
  MEDIC.Reinitialiser(p)
  p:SetHealth(p:GetMaxHealth())
  rep(ply, "[Medic] " .. p:Nick() .. " soigné.")
end)

cmd("medic_blesser", function(ply, args)
  local id = args[1]
  if not id or not MEDIC.Data.blessures[id] then return rep(ply, "Blessure inconnue (voir medic_blessures)") end
  local zone = args[2] or "thorax"
  local cote = (args[3] == "G" or args[3] == "D") and args[3] or nil
  local p = cible(ply, cote and args[4] or args[3])
  if not IsValid(p) then return rep(ply, "Joueur introuvable") end
  MEDIC.AjouterBlessure(p, { blessure = id, zone = zone, cote = cote, mecanisme = "CONTONDANT", degats = 30 })
  rep(ply, "[Medic] " .. id .. " -> " .. p:Nick())
end)

cmd("medic_acr", function(ply, args)
  local r = args[1] or "FV"
  if not MEDIC.Rythmes[r] then return rep(ply, "Rythme inconnu") end
  local p = cible(ply, args[2])
  if not IsValid(p) then return end
  MEDIC.DeclencherACR(p, r)
end)

cmd("medic_etat", function(ply, args)
  local p = cible(ply, args[1])
  if not IsValid(p) then return end
  local P = MEDIC.Etat(p)
  local V = P.vit
  rep(ply, string.format("[Medic] %s  vol %d ml (-%d %%)  FC %d  TA %d/%d  FR %d  SpO2 %d  T %.1f  GCS %d  EVA %d  rythme %s%s",
    p:Nick(), P.volume, P.perte_pct or 0, V.fc, V.tas, V.tad, V.fr, V.spo2, V.temp, V.gcs, V.douleur, V.rythme, P.acr and " (ACR)" or ""))
  for _, inst in ipairs(P.blessures) do
    local pend = {}
    for _, x in ipairs(inst.pending) do pend[#pend + 1] = x.id .. " " .. math.Round(x.reste) .. "s" end
    rep(ply, string.format("  %s %s %s k=%.2f int=%dml %s %s", inst.gueri and "[guéri]" or "-", inst.blessure, inst.zone .. (inst.cote or ""),
      inst.k, inst.perte_int_ml, #pend > 0 and ("-> " .. table.concat(pend, ", ")) or "", inst.suspendu_ventile and "(ventilé)" or ""))
  end
  if P.acr then rep(ply, "  causes réversibles : " .. table.concat(MEDIC.CausesReversibles(P), ", ")) end
end)

cmd("medic_blessures", function(ply)
  rep(ply, table.concat(MEDIC.BlessureIds, ", "))
end)
