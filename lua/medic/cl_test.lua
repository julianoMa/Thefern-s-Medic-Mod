--[[---------------------------------------------------------------------------
  Banc de test en jeu (admins). Commande : medic_test
  Menu Q > Utilitaires > Medic Mod > Banc de test.
  Cible : le patient visé (mannequin ou joueur), sinon vous-même.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local L = MEDIC.L

local function envoyer(op, ecrire)
  net.Start("MEDIC_Test")
  net.WriteUInt(op, 4)
  net.WriteEntity(LocalPlayer():GetEyeTrace().Entity or NULL)
  if ecrire then ecrire() end
  net.SendToServer()
end

local ZONES_TEST = { "", "tete", "cou", "thorax", "abdomen", "bassin", "brasG", "brasD", "jambeG", "jambeD" }
local TYPES = { "balle", "sniper", "chevrotine", "arme_blanche", "contondant", "chute", "explosion", "brulure",
  "electrique", "noyade", "toxique", "neurotoxique", "chimique", "ecrasement", "vehicule", "radiation" }

local function remplir(p)
  p:Help(L("test_aide"))
  p:Button(L("test_creer_mannequin")).DoClick = function() envoyer(1) end
  p:Button(L("test_sac")).DoClick = function() RunConsoleCommand("gm_giveswep", "weapon_medic_sac") end
  p:Button(L("test_fiche")).DoClick = function() RunConsoleCommand("medic_fiche") end

  -- Blessure à la carte
  p:Help("")
  p:Help(L("test_titre_blessure"))
  local cb = p:ComboBox(L("test_blessure"))
  local ids = table.Copy(MEDIC.BlessureIds)
  table.sort(ids, function(a, b) return MEDIC.NomBlessure(a) < MEDIC.NomBlessure(b) end)
  for _, id in ipairs(ids) do
    local B = MEDIC.Data.blessures[id]
    cb:AddChoice(MEDIC.NomBlessure(id) .. (B.kind == "complication" and " *" or ""), id)
  end
  cb:ChooseOptionID(1)
  local cz = p:ComboBox(L("test_zone"))
  cz:AddChoice(L("zone_global"), "")
  for _, z in ipairs(MEDIC.Zones) do cz:AddChoice(MEDIC.NomZone(z), z) end
  cz:ChooseOptionID(4)
  local cc = p:ComboBox(L("test_cote"))
  cc:AddChoice("-", "") cc:AddChoice(L("cote_D"), "D") cc:AddChoice(L("cote_G"), "G")
  cc:ChooseOptionID(2)
  p:Button(L("test_infliger")).DoClick = function()
    local _, id = cb:GetSelected()
    local _, z = cz:GetSelected()
    local _, c = cc:GetSelected()
    envoyer(2, function() net.WriteString(id or "") net.WriteString(z or "") net.WriteString(c or "") end)
  end

  -- Dégât simulé (passe par le vrai moteur de tirage)
  p:Help("")
  p:Help(L("test_titre_degat"))
  local ct = p:ComboBox(L("test_type"))
  for i, t in ipairs(TYPES) do ct:AddChoice(L("degat_" .. t), t) end
  ct:ChooseOptionID(1)
  local cz2 = p:ComboBox(L("test_zone"))
  for _, z in ipairs(ZONES_TEST) do
    local nom = z == "" and L("test_zone_auto") or MEDIC.NomZone(z:gsub("[GD]$", ""), z:match("[GD]$"))
    cz2:AddChoice(nom, z)
  end
  cz2:ChooseOptionID(4)
  local sl = vgui.Create("DNumSlider")
  sl:SetText(L("test_montant")) sl:SetMin(1) sl:SetMax(150) sl:SetDecimals(0) sl:SetValue(30)
  sl:SetDark(true)
  p:AddItem(sl)
  p:Button(L("test_simuler")).DoClick = function()
    local _, t = ct:GetSelected()
    local _, z = cz2:GetSelected()
    envoyer(3, function() net.WriteString(t or "balle") net.WriteUInt(math.Round(sl:GetValue()), 10) net.WriteString(z or "") end)
  end

  -- Arrêts cardiaques
  p:Help("")
  p:Help(L("test_titre_acr"))
  for _, r in ipairs({ "FV", "TVSP", "AESP", "ASYSTOLIE" }) do
    p:Button(L("test_acr", r)).DoClick = function() envoyer(4, function() net.WriteString(r) end) end
  end

  p:Help("")
  p:Button(L("test_soigner")).DoClick = function() envoyer(5) end
  p:Button(L("test_etat")).DoClick = function() envoyer(6) end
  p:Button(L("test_supprimer")).DoClick = function() envoyer(7) end
end

hook.Add("PopulateToolMenu", "MEDIC_Test", function()
  spawnmenu.AddToolMenuOption("Utilities", "Medic Mod", "medic_test", L("test_menu"), "", "", function(p)
    p:ClearControls()
    remplir(p)
  end)
end)

concommand.Add("medic_test", function()
  if IsValid(MEDIC.FenetreTest) then MEDIC.FenetreTest:Remove() end
  local fr = vgui.Create("DFrame")
  MEDIC.FenetreTest = fr
  fr:SetTitle(L("test_menu"))
  fr:SetSize(360, math.min(ScrH() - 60, 820))
  fr:SetPos(ScrW() - 380, 30)
  fr:MakePopup()
  fr:SetKeyboardInputEnabled(false)
  local sc = vgui.Create("DScrollPanel", fr)
  sc:Dock(FILL)
  local form = vgui.Create("DForm", sc)
  form:Dock(TOP)
  form:SetName(L("test_cible_info"))
  remplir(form)
end)
