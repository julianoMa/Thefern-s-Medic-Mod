--[[---------------------------------------------------------------------------
  Configuration en jeu (admins) : menu Q > Utilitaires > Medic Mod > Configuration,
  ou la commande medic_config. Présets Arcade / Réaliste / Simulation.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
local L = MEDIC.L

net.Receive("MEDIC_Reglages", function()
  local t = util.JSONToTable(net.ReadString())
  if t then MEDIC.AppliquerReglages(t) end
  hook.Run("MEDIC_ReglagesMAJ")
end)

local function envoyer(t)
  net.Start("MEDIC_Reglages")
  net.WriteUInt(1, 2)
  net.WriteString(util.TableToJSON(t))
  net.SendToServer()
end

local function preset(nom)
  net.Start("MEDIC_Reglages")
  net.WriteUInt(2, 2)
  net.WriteString(nom)
  net.SendToServer()
end

local function remplir(p)
  p:Help(L("rg_aide"))
  if not MEDIC.EstAdmin(LocalPlayer()) then p:Help(L("rg_admin")) return end
  p:Help(L("rg_presets"))
  for _, nom in ipairs(MEDIC.PresetsOrdre) do
    local b = p:Button(L("rg_preset_" .. nom))
    b.DoClick = function() preset(nom) end
    b:SetTooltip(L("rg_preset_" .. nom .. "_desc"))
  end
  local modifs = {}
  local cat
  for _, r in ipairs(MEDIC.Reglages) do
    if r.cat ~= cat then cat = r.cat p:Help("") p:Help(L(r.cat)) end
    local nom = L("rg_" .. r.k)
    local v = MEDIC.Config[r.k]
    if r.t == "bool" then
      local c = p:CheckBox(nom)
      c:SetChecked(v == true)
      c.OnChange = function(_, val) modifs[r.k] = val end
    elseif r.t == "num" then
      local s = p:NumSlider(nom, nil, r.min, r.max, r.dec or 0)
      s:SetValue(tonumber(v) or r.min)
      s.OnValueChanged = function(_, val) modifs[r.k] = val end
    elseif r.t == "choix" then
      local cb = p:ComboBox(nom)
      for _, c in ipairs(r.choix) do cb:AddChoice(c, c, c == v) end
      cb.OnSelect = function(_, _, val) modifs[r.k] = val end
    end
  end
  p:Help("")
  p:Button(L("rg_appliquer")).DoClick = function()
    if next(modifs) then envoyer(modifs) modifs = {} end
  end
end

hook.Add("PopulateToolMenu", "MEDIC_Reglages", function()
  spawnmenu.AddToolMenuOption("Utilities", "Medic Mod", "medic_reglages", L("rg_menu"), "", "", function(p)
    p:ClearControls()
    remplir(p)
    hook.Add("MEDIC_ReglagesMAJ", p, function() if IsValid(p) then p:ClearControls() remplir(p) end end)
  end)
end)

concommand.Add("medic_config", function()
  if IsValid(MEDIC.FenetreReglages) then MEDIC.FenetreReglages:Remove() end
  local fr = vgui.Create("DFrame")
  MEDIC.FenetreReglages = fr
  fr:SetTitle(L("rg_menu"))
  fr:SetSize(420, math.min(ScrH() - 60, 860))
  fr:Center()
  fr:MakePopup()
  local sc = vgui.Create("DScrollPanel", fr)
  sc:Dock(FILL)
  local form = vgui.Create("DForm", sc)
  form:Dock(TOP)
  form:SetName("Medic Mod")
  remplir(form)
end)
