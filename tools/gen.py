import json, data, re, imagerie
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lua", "medic") + "/"
JSON_OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)), "medic_blessures.json")
def lua(v, ind=0):
    p="  "*ind
    if isinstance(v, dict):
        if not v: return "{}"
        items=[]
        for k,x in v.items():
            key = k if re.match(r'^[A-Za-z_][A-Za-z0-9_]*$', str(k)) else '["%s"]'%k
            items.append(p+"  "+key+" = "+lua(x,ind+1))
        return "{\n"+",\n".join(items)+"\n"+p+"}"
    if isinstance(v, list):
        if not v: return "{}"
        if all(not isinstance(x,(dict,list)) for x in v): return "{ "+", ".join(lua(x) for x in v)+" }"
        return "{\n"+",\n".join(p+"  "+lua(x,ind+1) for x in v)+"\n"+p+"}"
    if isinstance(v,bool): return "true" if v else "false"
    if v is None: return "nil"
    if isinstance(v,(int,float)): return repr(v)
    return json.dumps(v, ensure_ascii=False)

tx = {k: dict(nom=a, niveau=b, type=c, note=d) for k,(a,b,c,d) in data.TX.items()}
mech = {k: dict(drapeaux=a, degat_ref=b, repartition=c, nb_zones=d) for k,(a,b,c,d) in data.MECH.items()}
inj = {}
for k,v in data.INJ.items():
    v=dict(v); v.pop("id")
    if not v["desc"]: v.pop("desc")
    inj[k]=v
bundle = dict(regles=dict(brulure_couverture_zone=[0.3,1.0], perte_plasma_ml_min_par_pct_scb=2, choc_brule_scb_min=20, exposition_repetee_mult=1.25, exposition_repetee_max=2.0, chance_max=0.95, echelle_degats=[0.5,2.0], acr_no_flow_deces_s=600, choc_hemorragique_pct=[15,30,40]), base=data.BASE, scb=data.SCB, traitements=tx, mecanismes=mech, ignores=data.IGNORED, chute_seuils=[dict(zone=z,degat_min=d,chance=c) for z,d,c in data.CHUTE_SEUILS], blessures=inj, table=data.Z, imagerie=imagerie.bundle())
json.dump(bundle, open(JSON_OUT,"w"), ensure_ascii=False, indent=1)

RUNTIME = r'''
--[[---------------------------------------------------------------------------
  Fonctions d'exécution (serveur). À adapter : ce sont des squelettes testables.
  Hook conseillé :
    hook.Add("ScalePlayerDamage","MEDIC_Hitgroup",function(ply,hg,dmg) ply.MedicLastHit={hg=hg,t=CurTime()} end)
    hook.Add("EntityTakeDamage","MEDIC_Injuries",function(ent,dmg)
      if not ent:IsPlayer() then return end
      for _,r in ipairs(MEDIC.RollDamage(ent,dmg)) do MEDIC.AddInjury(ent,r) end -- AddInjury : votre moteur
    end)
-----------------------------------------------------------------------------]]

MEDIC.HitgroupZone = {
  [HITGROUP_HEAD or 1] = "tete", [HITGROUP_CHEST or 2] = "thorax", [HITGROUP_STOMACH or 3] = "abdomen",
  [HITGROUP_LEFTARM or 4] = "bras", [HITGROUP_RIGHTARM or 5] = "bras",
  [HITGROUP_LEFTLEG or 6] = "jambe", [HITGROUP_RIGHTLEG or 7] = "jambe", [HITGROUP_GEAR or 10] = "bassin",
}
MEDIC.HitgroupSide = { [4]="G", [5]="D", [6]="G", [7]="D" }

-- Os ValveBiped -> zone (configurable pour les modèles non standards)
MEDIC.BoneZones = {
  {"ValveBiped.Bip01_Head1","tete"}, {"ValveBiped.Bip01_Neck1","cou"},
  {"ValveBiped.Bip01_Spine2","thorax"}, {"ValveBiped.Bip01_Spine4","thorax"},
  {"ValveBiped.Bip01_Spine1","abdomen"}, {"ValveBiped.Bip01_Spine","abdomen"}, {"ValveBiped.Bip01_Pelvis","bassin"},
  {"ValveBiped.Bip01_L_UpperArm","bras","G"}, {"ValveBiped.Bip01_L_Forearm","bras","G"}, {"ValveBiped.Bip01_L_Hand","bras","G"},
  {"ValveBiped.Bip01_R_UpperArm","bras","D"}, {"ValveBiped.Bip01_R_Forearm","bras","D"}, {"ValveBiped.Bip01_R_Hand","bras","D"},
  {"ValveBiped.Bip01_L_Thigh","jambe","G"}, {"ValveBiped.Bip01_L_Calf","jambe","G"}, {"ValveBiped.Bip01_L_Foot","jambe","G"},
  {"ValveBiped.Bip01_R_Thigh","jambe","D"}, {"ValveBiped.Bip01_R_Calf","jambe","D"}, {"ValveBiped.Bip01_R_Foot","jambe","D"},
}

-- Ordre de priorité de classification (un dégât peut porter plusieurs drapeaux)
MEDIC.MechanismOrder = { "EXPLOSION","BALLE","ELECTRIQUE","ARME_BLANCHE","BRULURE","CHIMIQUE","VEHICULE","CHUTE",
  "ECRASEMENT","NOYADE","NEUROTOXIQUE","TOXIQUE","SONIQUE","RADIATION","CONTONDANT" }

-- Renvoie la liste des mécanismes (BLAST+BURN -> les deux)
function MEDIC.Classify(dmg)
  local out = {}
  for _,m in ipairs(MEDIC.MechanismOrder) do
    for _,flag in ipairs(MEDIC.Data.mecanismes[m].drapeaux) do
      local v = _G[flag]
      if v and v ~= 0 and dmg:IsDamageType(v) then out[#out+1] = m break end
    end
  end
  if #out == 0 then out[1] = "CONTONDANT" end -- DMG_GENERIC
  return out
end

local function nearestBone(ply, pos)
  -- position nulle ou à plus de ~60 unités du joueur : non fiable
  if not pos or pos:IsZero() or pos:Distance(ply:WorldSpaceCenter()) > 60 then return nil end
  local best, bd
  for _,b in ipairs(MEDIC.BoneZones) do
    local id = ply:LookupBone(b[1])
    if id then
      local bp = ply:GetBonePosition(id)
      if bp then
        local d = bp:DistToSqr(pos)
        if not bd or d < bd then bd = d best = b end
      end
    end
  end
  if best then return best[2], best[3] end
end

local function weightedPick(tbl, exclude)
  local total = 0
  for z,w in pairs(tbl) do if not exclude[z] then total = total + w end end
  if total <= 0 then return nil end
  local r = math.Rand(0, total)
  for z,w in pairs(tbl) do if not exclude[z] then r = r - w if r <= 0 then return z end end end
end

-- Renvoie une liste {zone=..., cote="G"/"D"/nil}
function MEDIC.ResolveZones(ply, dmg, mech)
  local M = MEDIC.Data.mecanismes[mech]
  if M.nb_zones[2] == 0 then return { {zone="global"} } end
  local randSide = function(z) if z=="bras" or z=="jambe" then return math.random(2)==1 and "G" or "D" end end
  if mech == "BALLE" and ply.MedicLastHit and ply.MedicLastHit.t == CurTime() then
    local hg = ply.MedicLastHit.hg
    local z = MEDIC.HitgroupZone[hg]
    if z then
      -- affinage tête/cou et abdomen/bassin par os
      local bz = nearestBone(ply, dmg:GetDamagePosition())
      if (z=="tete" and bz=="cou") or (z=="abdomen" and bz=="bassin") then z = bz end
      return { {zone=z, cote=MEDIC.HitgroupSide[hg]} }
    end
  end
  if mech == "CHUTE" then
    local out, d = {}, dmg:GetDamage()
    for _,s in ipairs(MEDIC.Data.chute_seuils) do
      if d >= s.degat_min and math.random() < s.chance then out[#out+1] = {zone=s.zone, cote=(s.zone=="jambe" and nil or randSide(s.zone))} end
    end
    out[1].cote = nil -- jambe : les deux côtés (appliquer aux deux ou tirer par côté)
    return out
  end
  local out, used = {}, {}
  local z, side = nearestBone(ply, dmg:GetDamagePosition())
  if z then out[1] = {zone=z, cote=side} used[z] = true end
  local n = math.random(M.nb_zones[1], M.nb_zones[2])
  while #out < n do
    local pick = weightedPick(M.repartition, used)
    if not pick then break end
    used[pick] = true
    out[#out+1] = {zone=pick, cote=randSide(pick)}
  end
  if MEDIC.Data.table[mech].global then out[#out+1] = {zone="global"} end
  return out
end

-- Tirage des blessures d'une zone. Les blessures de gravité >= 3 voient leur chance
-- multipliée par clamp(dégâts / dégât_ref, 0.5, 2). Un 'groupe' = une seule blessure du groupe.
function MEDIC.RollZone(mech, zone, amount, variant)
  local T = MEDIC.Data.table[mech] and MEDIC.Data.table[mech][zone]
  if not T then return {} end
  local ref = MEDIC.Data.mecanismes[mech].degat_ref
  local scale = math.Clamp(amount / ref, 0.5, 2)
  local res, groups = {}, {}
  for _,e in ipairs(T.entrees) do
    if amount >= e.degat_min then
      local inj = MEDIC.Data.blessures[e.blessure]
      local p = e.chance
      if inj.gravite >= 3 then p = p * scale end
      if variant == "SNIPER" and inj.gravite >= 4 then p = p * 1.5 end
      if variant == "BUCKSHOT" and inj.gravite >= 3 then p = p * 0.5 end
      if e.groupe then
        groups[e.groupe] = groups[e.groupe] or {}
        table.insert(groups[e.groupe], {id=e.blessure, p=p})
      elseif e.chance >= 1 or math.random() < math.min(p, 0.95) then
        res[#res+1] = e.blessure
      end
    end
  end
  for _,g in pairs(groups) do
    local total = 0
    for _,x in ipairs(g) do total = total + x.p end
    local r = math.random() * math.max(total, 1) -- si total < 1, le reste = rien
    for _,x in ipairs(g) do r = r - x.p if r <= 0 then res[#res+1] = x.id break end end
  end
  if #res == 0 and T.fallback and amount >= 3 then res[1] = T.fallback end
  return res
end

-- Point d'entrée : renvoie { {blessure=id, zone=..., cote=..., mecanisme=..., degats=...}, ... }
function MEDIC.RollDamage(ply, dmg)
  local amount, out = dmg:GetDamage(), {}
  local variant = (DMG_SNIPER and dmg:IsDamageType(DMG_SNIPER) and "SNIPER") or (DMG_BUCKSHOT and dmg:IsDamageType(DMG_BUCKSHOT) and "BUCKSHOT") or nil
  for _,mech in ipairs(MEDIC.Classify(dmg)) do
    for _,z in ipairs(MEDIC.ResolveZones(ply, dmg, mech)) do
      local passes = (variant == "BUCKSHOT" and mech == "BALLE") and math.random(1,3) or 1
      for _=1,passes do
        for _,id in ipairs(MEDIC.RollZone(mech, z.zone, amount, variant)) do
          out[#out+1] = {blessure=id, zone=z.zone, cote=z.cote, mecanisme=mech, degats=amount}
        end
      end
    end
  end
  return out
end
'''
with open(OUT+"sh_donnees.lua","w") as f:
    f.write("--[[ Moteur de blessures : données générées. Unités : secondes de jeu, ml/min, deltas sur constantes.\n")
    f.write("  Effets de traitement : stop_saignement | saignement*X | saignement_interne*X | douleur-N | stabilise (fige les minuteries)\n")
    f.write("  | ralentit (minuteries x0.5) | accelere (x2) | previent:<complication> | guerison | transforme:<blessure> | rosc:<p>\n]]\n")
    f.write("MEDIC = MEDIC or {}\nMEDIC.Data = "+lua(bundle)+"\n")
    f.write(RUNTIME)
print("ok")
