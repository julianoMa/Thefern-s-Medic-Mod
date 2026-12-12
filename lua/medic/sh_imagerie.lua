--[[---------------------------------------------------------------------------
  Imagerie médicale (échographie de terrain, radio, scanner, IRM à l'hôpital).
  Données : MEDIC.Data.imagerie (tools/imagerie.py -> sh_donnees.lua).
  Chaque blessure laisse des "calques" (images superposées) sur l'image de
  base de l'examen, au bon endroit, du bon côté, avec une opacité qui dépend
  du sang perdu par CETTE blessure (perte_int_ml). Les tirages (sensibilité,
  variante, décalage) sont mémorisés par blessure : refaire l'examen donne la
  même image.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Imaging = MEDIC.Imaging or {}
local IM = MEDIC.Imaging
local D = MEDIC.Data.imagerie
local C = MEDIC.Config

IM.CalqueIds, IM.CalqueIdx = {}, {}
for id in pairs(D.calques) do IM.CalqueIds[#IM.CalqueIds + 1] = id end
table.sort(IM.CalqueIds)
for i, id in ipairs(IM.CalqueIds) do IM.CalqueIdx[id] = i end
IM.ExamIds = { "echo", "radio", "scanner", "irm" }
IM.ZoneIds = { "tete", "cou", "thorax", "abdomen", "bassin", "bras", "jambe" }
IM.Appareils = { radio = "medic_radio", scanner = "medic_scanner", irm = "medic_irm" }
local function indexOf(t, v) for i, x in ipairs(t) do if x == v then return i end end end
IM.IndexOf = indexOf

if SERVER then
  util.AddNetworkString("MEDIC_ImgRequest")
  util.AddNetworkString("MEDIC_ImgResult")

  function IM.GetInstances(patient) return patient.Medic and patient.Medic.blessures or {} end
  function IM.GetVitals(patient)
    local P = MEDIC.Etat(patient)
    return { tas = P.vit.tas, acr = P.acr ~= nil }
  end
  function IM.OperatorLevel(ply)
    return hook.Run("MEDIC_NiveauOperateur", ply) or C.NiveauParDefaut or "medecin"
  end
  -- Appareil d'imagerie proche du patient et du soignant
  function IM.Appareil(ply, patient, exam)
    local cls = IM.Appareils[exam]
    if not cls then return nil end
    local pos = MEDIC.PosPatient(patient)
    for _, e in ipairs(ents.FindInSphere(pos, C.DistanceAppareil)) do
      if e:GetClass() == cls and ply:GetPos():Distance(e:GetPos()) <= C.DistanceAppareil + 100 then return e end
    end
  end
  function IM.CanRun(ply, patient, exam)
    if exam == "echo" then
      local ok, err = MEDIC.PeutAgir(ply, patient, "echo")
      if not ok then return false, err or "err_refuse" end
    else
      if not IM.Appareil(ply, patient, exam) then return false, "err_img_appareil" end
      if not (IsValid(ply) and ply:Alive()) then return false end
    end
    if hook.Run("MEDIC_ImagingCanRun", ply, patient, exam) == false then return false, "err_refuse" end
    return true
  end

  local function seed(inst, s) return tonumber(util.CRC(tostring(inst.uid) .. ":" .. s)) end
  local function roll(inst, key, p)
    inst.img = inst.img or {}
    if inst.img[key] == nil then inst.img[key] = math.random() < p end
    return inst.img[key]
  end
  local METAL_TOUJOURS = { plaie_eclat = true, lesion_cerebrale_majeure = true }
  local function hasMetal(inst)
    if METAL_TOUJOURS[inst.blessure] then return true end
    local m = D.mecanisme[inst.mecanisme or ""]
    return m ~= nil and roll(inst, "metal", 0.7)
  end
  IM.HasMetal = hasMetal
  function IM.PatientHasMetal(patient)
    for _, inst in ipairs(IM.GetInstances(patient)) do if hasMetal(inst) then return inst end end
  end
  local function cote(inst, s)
    if s.cote == "D" or s.cote == "G" then return s.cote end
    if s.cote ~= "hasard" and inst.cote then return inst.cote end
    return (seed(inst, "cote") % 2 == 0) and "D" or "G"
  end

  -- Calques d'un examen sur une zone. mult = sensibilité liée au niveau de l'opérateur
  function IM.Compute(patient, exam, zone, mult)
    local layers, crs, now, uniq = {}, {}, CurTime(), {}
    local P = MEDIC.Etat(patient)
    local function add(inst, cid, s, alpha, crText)
      local Cq = D.calques[cid]; if not Cq then return end
      local sd = seed(inst, cid)
      local cr
      if crText then
        crText = MEDIC.CR(crText)
        cr = indexOf(crs, crText) or (#crs + 1); crs[cr] = crText
      end
      layers[#layers + 1] = { c = IM.CalqueIdx[cid], v = (sd % Cq.var), a = alpha or 1,
        g = (Cq.lat and cote(inst, s or {}) == "G") or false, dx = (sd % 21) - 10, dy = (math.floor(sd / 21) % 21) - 10, cr = cr }
    end
    for _, inst in ipairs(IM.GetInstances(patient)) do
      local list, nPropres = {}, 0
      if MEDIC.EstActive(P, inst) then
        local sig = D.signes[inst.blessure]
        for _, s in ipairs(sig and sig[exam] or {}) do list[#list + 1] = s end
        nPropres = #list
        local mech = D.mecanisme[inst.mecanisme or ""]
        for _, s in ipairs(mech and mech[exam] or {}) do list[#list + 1] = s end
      elseif hasMetal(inst) then
        -- une blessure guérie garde son projectile
        local mech = D.mecanisme[inst.mecanisme or ""]
        for _, s in ipairs(mech and mech[exam] or {}) do list[#list + 1] = s end
      end
      for i, s in ipairs(list) do
        local z = s.zone or inst.zone
        if z == zone then
          local cid = string.Replace(s.calque, "{z}", z)
          for tx in pairs(inst.traitements or {}) do
            local sub = D.substitutions[tx]; if sub and sub[cid] then cid = sub[cid] end
          end
          local vu
          if s.tag == "metal" and string.find(s.calque, "projectile", 1, true) then vu = hasMetal(inst)
          else vu = roll(inst, exam .. ":" .. i, math.min(1, s.sens * (mult or 1))) end
          local ml = inst.perte_int_ml or 0
          if vu and D.calques[cid] and (not s.apres_s or now - (inst.t or 0) >= s.apres_s) and (not s.seuil_ml or ml >= s.seuil_ml) then
            local a = s.ref_ml and math.Clamp(ml / s.ref_ml, D.regles.ml_alpha_min, 1) or 1
            local u = (i > nPropres) and (cid .. cote(inst, s)) or nil
            if not (u and uniq[u]) then if u then uniq[u] = true end add(inst, cid, s, a, s.cr) end
          end
        end
      end
    end
    -- dispositifs en place (drain, sonde, attelle...)
    for _, d in pairs(P.dispositifs) do
      for _, f in ipairs(D.dispositifs[d.tx] or {}) do
        local cid = string.Replace(f, "{z}", d.zone or "")
        local Cq = D.calques[cid]
        if Cq and string.find(Cq.base, exam .. "/" .. zone .. "/", 1, true) == 1 then
          add({ uid = d.tx .. (d.zone or "") .. (d.cote or ""), cote = d.cote }, cid, {}, 1, nil)
        end
      end
    end
    if #crs == 0 then crs[1] = MEDIC.CR(D.normal[exam] and D.normal[exam][zone] or "Examen sans anomalie visible.") end
    return layers, crs
  end

  local function send(ply, patient, exam, res)
    net.Start("MEDIC_ImgResult")
    net.WriteString(patient:Nick())
    net.WriteUInt(indexOf(IM.ExamIds, exam), 3)
    net.WriteUInt(#res, 3)
    local show = C.ImagerieCompteRendu
    for _, r in ipairs(res) do
      net.WriteUInt(indexOf(IM.ZoneIds, r.zone), 3)
      net.WriteUInt(#r.layers, 8)
      for _, L in ipairs(r.layers) do
        net.WriteUInt(L.c, 10); net.WriteUInt(L.v, 3); net.WriteUInt(math.Round(L.a * 63), 6)
        net.WriteBool(L.g); net.WriteInt(L.dx, 6); net.WriteInt(L.dy, 6); net.WriteUInt(L.cr or 0, 5)
      end
      net.WriteUInt(show and #r.crs or 0, 5)
      if show then for _, t in ipairs(r.crs) do net.WriteString(t) end end
    end
    net.Send(ply)
  end

  function IM.Demander(ply, patient, exam, zones)
    if (ply.MedicImgNext or 0) > CurTime() then return end
    ply.MedicImgNext = CurTime() + (C.ImagerieCooldown or 5)
    local E = D.examens[exam]
    local valides = {}
    for _, z in ipairs(zones) do if E.zones[z] then valides[#valides + 1] = z end end
    if #valides == 0 then return MEDIC.Message(ply, "err_img_zone") end
    local ok, why = IM.CanRun(ply, patient, exam)
    if not ok then return MEDIC.Message(ply, why or "err_refuse") end
    local lvl = IM.OperatorLevel(ply)
    local mult = E.mult_niveau[lvl]
    if exam == "echo" and not mult then return MEDIC.Message(ply, "err_img_niveau") end
    local v = IM.GetVitals(patient)
    if not E.patient_instable_ok and (v.acr or (v.tas or 120) < D.regles.tas_min_instable) then
      return MEDIC.Message(ply, "err_img_instable", E.nom)
    end
    if not E.metal_ok then
      local metal = IM.PatientHasMetal(patient)
      if metal then
        if not C.IRMMetalAccident then return MEDIC.Message(ply, "err_img_metal") end
        MEDIC.AjouterBlessure(patient, { blessure = "plaie_profonde", zone = metal.zone, cote = metal.cote, mecanisme = "ARME_BLANCHE" })
      end
    end
    local echelle = C.ImagerieEchelleDelais or 1
    local delai = (#valides > 1 and E.efast) or (E.acquisition * #valides)
    delai = (delai + E.lecture) * echelle
    local function terminer()
      if not (IsValid(ply) and IsValid(patient) and patient:Alive()) then return end
      if ply:GetPos():Distance(MEDIC.PosPatient(patient)) > (E.distance_max + C.DistanceAppareil) * 2 then return MEDIC.Message(ply, "err_interrompu") end
      local res = {}
      for _, z in ipairs(valides) do
        local layers, crs = IM.Compute(patient, exam, z, mult or 1)
        res[#res + 1] = { zone = z, layers = layers, crs = crs }
        hook.Run("MEDIC_ImagingDone", ply, patient, exam, z, layers, crs)
      end
      send(ply, patient, exam, res)
      local zn = {}
      for _, z in ipairs(valides) do zn[#zn + 1] = MEDIC.NomZone(z) end
      MEDIC.Journal(patient, MEDIC.L("j_imagerie", E.nom, table.concat(zn, ", ")), ply)
    end
    if exam == "echo" then
      -- la sonde est tenue : action minutée du soignant
      MEDIC.Lancer(ply, patient, delai, E.nom, terminer)
    else
      MEDIC.Message(ply, "msg_img_cours", E.nom, math.Round(delai))
      timer.Simple(delai, terminer)
    end
  end

  net.Receive("MEDIC_ImgRequest", function(_, ply)
    local patient = MEDIC.PatientDe(net.ReadEntity())
    local exam = IM.ExamIds[net.ReadUInt(3)]
    local n = net.ReadUInt(3)
    local zones = {}
    for i = 1, n do zones[i] = IM.ZoneIds[net.ReadUInt(3)] end
    if not (IsValid(patient) and exam and ply:Alive()) then return end
    IM.Demander(ply, patient, exam, zones)
  end)
end

if CLIENT then
  -- Images : materials/medic/img/<examen>/<zone>_<vue>[_<fenetre>|_<frame>].png
  --          materials/medic/img/calques/<calque>_<variante>.png
  local MATS = {}
  local function mat(path) if not MATS[path] then MATS[path] = Material(path, "smooth mips") end return MATS[path] end
  local BLEND = {
    add = function() render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE, BLENDFUNC_ADD) end,
    mul = function() render.OverrideBlend(true, BLEND_DST_COLOR, BLEND_ZERO, BLENDFUNC_ADD) end,
  }

  function IM.Request(patient, exam, zones)
    net.Start("MEDIC_ImgRequest")
    net.WriteEntity(patient)
    net.WriteUInt(indexOf(IM.ExamIds, exam), 3)
    net.WriteUInt(#zones, 3)
    for _, z in ipairs(zones) do net.WriteUInt(indexOf(IM.ZoneIds, z), 3) end
    net.SendToServer()
  end

  function IM.DrawView(exam, zone, vue, layers, x, y, s, fen, cote)
    local base = "medic/img/" .. exam .. "/" .. zone .. "_" .. vue
    local anims = {}
    for _, L in ipairs(layers) do local Cq = D.calques[IM.CalqueIds[L.c]]; if Cq and Cq.anim then anims[Cq.anim] = true end end
    if exam == "scanner" then base = base .. "_" .. (fen or "parenchyme")
    elseif exam == "echo" then
      local speed = anims.immobile and 0 or anims.glissement_absent and 0 or anims.fibrillation and 24 or anims.contraction_faible and 2 or 6
      base = base .. "_" .. ((speed == 0) and 1 or (math.floor(CurTime() * speed) % 4 + 1))
    end
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(mat(base .. ".png"))
    surface.DrawTexturedRect(x, y, s, s)
    local key = exam .. "/" .. zone .. "/" .. vue
    for _, L in ipairs(layers) do
      local id = IM.CalqueIds[L.c]; local Cq = D.calques[id]
      local onThisSide = (cote == nil) or ((L.g and "G" or "D") == cote)
      if Cq and Cq.base == key and onThisSide and D.ancres[key] and D.ancres[key][Cq.ancre] then
        local A = D.ancres[key][Cq.ancre]
        local ax = (L.g and Cq.lat) and (1 - A[1] - A[3]) or A[1]
        local alpha = L.a * ((exam == "scanner" and Cq.fen and Cq.fen ~= fen) and 0.35 or 1)
        local px, py = x + ax * s + L.dx * s / 512, y + A[2] * s + L.dy * s / 512
        if BLEND[Cq.mode] then BLEND[Cq.mode]() end
        surface.SetDrawColor(255, 255, 255, alpha * 255)
        surface.SetMaterial(mat("medic/img/calques/" .. id .. "_" .. (L.v + 1) .. ".png"))
        if L.g and Cq.lat then surface.DrawTexturedRectUV(px, py, A[3] * s, A[4] * s, 1, 0, 0, 1)
        else surface.DrawTexturedRect(px, py, A[3] * s, A[4] * s) end
        if BLEND[Cq.mode] then render.OverrideBlend(false) end
        if Cq.anim == "bulles" or Cq.anim == "doppler_turbulent" then
          local t = CurTime()
          for k = 1, 12 do
            local u, v = (math.sin(t * 3 + k * 1.7) + 1) / 2, (math.cos(t * 2.3 + k * 2.9) + 1) / 2
            if Cq.anim == "bulles" then surface.SetDrawColor(255, 255, 255, 220)
            else surface.SetDrawColor(k % 2 == 0 and 220 or 40, 40, k % 2 == 0 and 40 or 220, 200) end
            surface.DrawRect(px + u * A[3] * s, py + v * A[4] * s, 3, 3)
          end
        end
      end
    end
    surface.SetDrawColor(255, 255, 255, exam == "echo" and 60 or 25)
    surface.SetMaterial(mat("medic/img/bruit.png"))
    local o = exam == "echo" and (math.floor(CurTime() * 20) % 8) / 8 or 0
    surface.DrawTexturedRectUV(x, y, s, s, o, o, o + 2, o + 2)
  end

  net.Receive("MEDIC_ImgResult", function()
    local nom = net.ReadString()
    local exam = IM.ExamIds[net.ReadUInt(3)]
    local res = {}
    for r = 1, net.ReadUInt(3) do
      local zone = IM.ZoneIds[net.ReadUInt(3)]
      local layers = {}
      for i = 1, net.ReadUInt(8) do
        layers[i] = { c = net.ReadUInt(10), v = net.ReadUInt(3), a = net.ReadUInt(6) / 63, g = net.ReadBool(),
                      dx = net.ReadInt(6), dy = net.ReadInt(6), cr = net.ReadUInt(5) }
      end
      local crs = {}
      for i = 1, net.ReadUInt(5) do crs[i] = net.ReadString() end
      res[r] = { zone = zone, layers = layers, crs = crs }
    end
    IM.Open(nom, exam, res)
  end)

  -- Visionneuse : un onglet par zone, une vignette par vue, fenêtres au scanner
  function IM.Open(nom, exam, res)
    local E = D.examens[exam]
    local fr = vgui.Create("DFrame")
    fr:SetTitle(E.nom .. " : " .. nom)
    fr:SetSize(math.min(ScrW() - 40, 1000), math.min(ScrH() - 40, 760))
    fr:Center()
    fr:MakePopup()
    local fen = "parenchyme"
    local courant = 1
    local haut = 30
    local barre = vgui.Create("DPanel", fr)
    barre:SetPos(8, haut) barre:SetSize(fr:GetWide() - 16, 26) barre.Paint = nil
    for i, r in ipairs(res) do
      local b = vgui.Create("DButton", barre)
      b:SetText(MEDIC.NomZone(r.zone)) b:SetSize(110, 24) b:SetPos((i - 1) * 114, 0)
      b.DoClick = function() courant = i end
    end
    if exam == "scanner" then
      for i, f in ipairs(E.fenetres) do
        local b = vgui.Create("DButton", barre)
        b:SetText(MEDIC.L("fenetre_" .. f)) b:SetSize(110, 24) b:SetPos(barre:GetWide() - (4 - i) * 114, 0)
        b.DoClick = function() fen = f end
      end
    end
    local view = vgui.Create("DPanel", fr)
    view:SetPos(8, haut + 32)
    view:SetSize(fr:GetWide() - 16, fr:GetTall() - haut - 32 - 150)
    view.Paint = function(_, w, h)
      surface.SetDrawColor(0, 0, 0, 255); surface.DrawRect(0, 0, w, h)
      local r = res[courant]
      if not r then return end
      local vues = {}
      for _, v in ipairs(E.zones[r.zone] or {}) do
        if exam == "echo" and v == "pleural" then vues[#vues + 1] = { v, "D" }; vues[#vues + 1] = { v, "G" }
        else vues[#vues + 1] = { v } end
      end
      local s = math.min(h, (w - 10 * (#vues - 1)) / math.max(#vues, 1))
      local x0 = (w - (#vues * s + (#vues - 1) * 10)) / 2
      for i, vv in ipairs(vues) do
        local px = x0 + (i - 1) * (s + 10)
        IM.DrawView(exam, r.zone, vv[1], r.layers, px, (h - s) / 2, s, fen, vv[2])
        draw.SimpleText(MEDIC.L("vue_" .. vv[1]) .. (vv[2] and (" " .. MEDIC.L("cote_" .. vv[2])) or ""), "MedicPetit", px + 6, (h - s) / 2 + 4, Color(255, 255, 0))
        if exam ~= "echo" then draw.SimpleText("D", "MedicMoyen", px + 6, (h - s) / 2 + s - 24, color_white) end
      end
    end
    local txt = vgui.Create("RichText", fr)
    txt:SetPos(8, fr:GetTall() - 145) txt:SetSize(fr:GetWide() - 16, 138)
    local last
    txt.Think = function(self)
      if last == courant then return end
      last = courant
      self:SetText("")
      local r = res[courant]
      self:InsertColorChange(255, 255, 255, 255)
      if r and #r.crs > 0 then
        self:AppendText(MEDIC.L("img_cr") .. "\n")
        for _, c in ipairs(r.crs) do self:AppendText("• " .. c .. "\n") end
      else
        self:AppendText(MEDIC.L("img_pas_cr"))
      end
    end
  end
end
