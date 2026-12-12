--[[---------------------------------------------------------------------------
  Pharmacologie
  Chaque administration crée une "dose active" dont le niveau suit :
    montée linéaire pendant le délai d'action (selon la voie), puis décroissance
    exponentielle (constante tau). Le niveau est exprimé dans l'unité du produit.
  effets(niv, P) renvoie les deltas appliqués aux constantes à ce niveau.
  Les perfusions (remplissage, transfusion, noradrénaline) ont un débit.
  Les effets "blessures" (guérison, prévention...) viennent des données de
  blessures (traitement = id du médicament) et s'appliquent à la prise d'effet.

  Les doses sont celles d'un adulte de 70-80 kg, inspirées des protocoles
  préhospitaliers français. C'est un jeu : aucune valeur ne doit servir en vrai.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Voies = { "IV", "IO", "IM", "IN", "SC", "PO", "INH" }
MEDIC.VoieIdx = {}
for i, v in ipairs(MEDIC.Voies) do MEDIC.VoieIdx[v] = i end
-- Voies qui exigent un abord vasculaire
MEDIC.VoiesVasculaires = { IV = "vvp", IO = "vio" }

local function clamp(x, a, b) return math.max(a, math.min(b, x)) end

MEDIC.Pharmaco = {
  adrenaline = {
    classe = "catecholamine",
    presentations = {
      { dose = 1,   unite = "mg", voies = { "IV", "IO" }, label = "1 mg IV/IO (ACR, toutes les 4 min)" },
      { dose = 0.5, unite = "mg", voies = { "IM" },       label = "0,5 mg IM (anaphylaxie)" },
      { dose = 0.1, unite = "mg", voies = { "IV", "IO" }, label = "Bolus 0,1 mg IV (choc, titration)" },
    },
    delai = { IV = 15, IO = 20, IM = 120 }, tau = 200,
    effets = function(niv, P)
      return { fc = clamp(niv * 60, 0, 70), tas = clamp(niv * 90, 0, 90) }
    end,
    surdosage = { seuil = 0.5, rythme = "TV", chance = 0.04, texte = "tachycardie_extreme" },
    indic = "ACR (1 mg toutes les 4 min, après le 3e choc si choquable), anaphylaxie (0,5 mg IM), choc réfractaire (titration).",
    ci = "Bolus de 1 mg IV chez un patient qui a un pouls : tachycardie ventriculaire.",
  },
  amiodarone = {
    classe = "antiarythmique",
    presentations = {
      { dose = 300, unite = "mg", voies = { "IV", "IO" }, label = "300 mg IV/IO (ACR, après le 3e choc)" },
      { dose = 150, unite = "mg", voies = { "IV", "IO" }, label = "150 mg IV/IO (ACR, après le 5e choc ; ou TV avec pouls)" },
    },
    delai = { IV = 30, IO = 35 }, tau = 900,
    effets = function(niv, P)
      if P.acr then return {} end
      return { fc = -clamp(niv * 0.06, 0, 25), tas = -clamp(niv * 0.05, 0, 25) }
    end,
    surdosage = { seuil = 900, texte = "bradycardie_hypotension", effets = { fc = -30, tas = -25 } },
    indic = "FV / TV sans pouls résistantes aux chocs (300 mg puis 150 mg). TV avec pouls stable.",
    ci = "Aucun effet sur un rythme non choquable.",
  },
  atropine = {
    classe = "parasympatholytique",
    presentations = {
      { dose = 0.5, unite = "mg", voies = { "IV", "IO", "IM" }, label = "0,5 mg IV (bradycardie)" },
      { dose = 1,   unite = "mg", voies = { "IV", "IO", "IM" }, label = "1 mg IV/IM" },
      { dose = 2,   unite = "mg", voies = { "IV", "IO", "IM" }, label = "2 mg IV/IM (intoxication neurotoxique, à répéter)" },
    },
    delai = { IV = 20, IO = 25, IM = 90 }, tau = 1200,
    effets = function(niv, P)
      return { fc = clamp(niv * 22, 0, 60), mydriase = niv >= 1 and 1 or 0 }
    end,
    surdosage = { seuil = 4, sauf = "syndrome_cholinergique", texte = "syndrome_atropinique", effets = { fc = 30, gcs = -2, temp = 1 } },
    indic = "Bradycardie mal tolérée, choc neurogénique (avec noradrénaline), syndrome cholinergique (doses répétées).",
    ci = "Inutile en asystolie dans les recommandations actuelles.",
  },
  pralidoxime = {
    classe = "antidote",
    presentations = { { dose = 1000, unite = "mg", voies = { "IV", "IM" }, label = "1 g IV lente / IM (organophosphorés)" } },
    delai = { IV = 60, IM = 180 }, tau = 3600,
    effets = function() return {} end,
    indic = "Intoxication par neurotoxique organophosphoré, en complément de l'atropine.",
  },
  acide_tranexamique = {
    classe = "antifibrinolytique",
    presentations = { { dose = 1000, unite = "mg", voies = { "IV", "IO" }, label = "1 g IV en 10 min" } },
    delai = { IV = 60, IO = 60 }, tau = 5400,
    effets = function() return {} end,
    fenetre = 10800, -- inefficace au-delà de 3 h après le traumatisme
    indic = "Hémorragie traumatique, dans les 3 heures. Réduit le saignement interne.",
    ci = "Au-delà de 3 h : inefficace.",
  },
  noradrenaline = {
    classe = "catecholamine",
    perfusion = true,
    presentations = {
      { dose = 0.25, unite = "mg/h", voies = { "IV", "IO" }, label = "PSE 0,25 mg/h" },
      { dose = 0.5,  unite = "mg/h", voies = { "IV", "IO" }, label = "PSE 0,5 mg/h" },
      { dose = 1,    unite = "mg/h", voies = { "IV", "IO" }, label = "PSE 1 mg/h" },
      { dose = 2,    unite = "mg/h", voies = { "IV", "IO" }, label = "PSE 2 mg/h" },
    },
    delai = { IV = 60, IO = 60 }, tau = 120,
    effets = function(niv, P)
      -- moins efficace si le patient est vide (hypovolémie non compensée)
      local vide = clamp(1 - (P.perte_pct or 0) / 60, 0.3, 1)
      return { tas = clamp(niv * 35, 0, 70) * vide, fc = clamp(niv * 5, 0, 15) }
    end,
    surdosage = { seuil = 3, texte = "hta", effets = { tas = 40 } },
    indic = "Choc vasoplégique (neurogénique, septique) ; hémorragique seulement après remplissage, pour une TAS cible de 80-90.",
    ci = "Patient non rempli : peu efficace.",
  },
  morphine = {
    classe = "opioide",
    presentations = {
      { dose = 2,  unite = "mg", voies = { "IV", "IO" }, label = "2 mg IV (titration toutes les 5 min)" },
      { dose = 5,  unite = "mg", voies = { "IV", "IO", "SC" }, label = "5 mg IV / SC" },
      { dose = 10, unite = "mg", voies = { "SC", "IM" }, label = "10 mg SC / IM" },
    },
    delai = { IV = 120, IO = 120, SC = 600, IM = 600 }, tau = 2400,
    effets = function(niv, P)
      local antag = P.antagoniste_opioide or 0
      local n = niv * (1 - antag)
      return { douleur = -clamp(n * 0.7, 0, 7), fr = -clamp(n * 0.35, 0, 10), tas = -clamp(n * 0.8, 0, 15),
               gcs = -clamp((n - 8) * 0.3, 0, 8), myosis = n >= 5 and 1 or 0, apnee = n >= 28 and 1 or 0 }
    end,
    surdosage = { seuil = 18, texte = "depression_respiratoire" },
    indic = "Douleur intense (EVA >= 6). Titration 2-3 mg toutes les 5 min.",
    ci = "Hypotension, détresse respiratoire, trouble de conscience. Antidote : naloxone.",
  },
  ketamine = {
    classe = "anesthesique",
    presentations = {
      { dose = 20,  unite = "mg", voies = { "IV", "IO" }, label = "20 mg IV (analgésie, 0,25 mg/kg)" },
      { dose = 50,  unite = "mg", voies = { "IN", "IM" }, label = "50 mg IN / IM (analgésie)" },
      { dose = 150, unite = "mg", voies = { "IV", "IO" }, label = "150 mg IV (induction, 2 mg/kg)" },
    },
    delai = { IV = 30, IO = 40, IN = 240, IM = 240 }, tau = 600,
    effets = function(niv, P)
      return { douleur = -clamp(niv * 0.12, 0, 7), tas = clamp(niv * 0.12, 0, 15), fc = clamp(niv * 0.12, 0, 15),
               gcs = -clamp((niv - 50) * 0.12, 0, 12), halluc = clamp((niv - 15) / 60, 0, 1), sed = niv >= 100 and 1 or 0 }
    end,
    indic = "Analgésie du traumatisé (préserve la TA et la ventilation). Induction pour l'intubation (150 mg).",
    ci = "Effets dissociatifs (hallucinations).",
  },
  etomidate = {
    classe = "anesthesique",
    presentations = { { dose = 20, unite = "mg", voies = { "IV", "IO" }, label = "20 mg IV (induction, 0,3 mg/kg)" } },
    delai = { IV = 30, IO = 40 }, tau = 300,
    effets = function(niv, P) return { gcs = -clamp(niv * 0.8, 0, 12), tas = -clamp(niv * 0.3, 0, 6), sed = niv >= 10 and 1 or 0 } end,
    indic = "Induction pour l'intubation (séquence rapide avec la célocurine).",
  },
  suxamethonium = {
    classe = "curare",
    presentations = { { dose = 100, unite = "mg", voies = { "IV", "IO" }, label = "100 mg IV (célocurine, 1 mg/kg)" } },
    delai = { IV = 45, IO = 55 }, tau = 360,
    effets = function(niv, P) return { curare = niv >= 30 and 1 or 0, apnee = niv >= 30 and 1 or 0 } end,
    indic = "Curarisation pour l'intubation en séquence rapide. Apnée immédiate : ventiler ou intuber.",
    ci = "Patient non intubé et non ventilé : désaturation rapide. Contre-indiqué en hyperkaliémie (crush).",
  },
  paracetamol = {
    classe = "antalgique",
    presentations = {
      { dose = 1000, unite = "mg", voies = { "IV", "PO" }, label = "1 g IV en 15 min / PO" },
    },
    delai = { IV = 600, PO = 1200 }, tau = 7200,
    effets = function(niv) return { douleur = -clamp(niv / 450, 0, 2) } end,
    surdosage = { seuil = 4500, texte = "hepatotoxique" },
    indic = "Douleur faible à modérée, en association.",
  },
  meopa = {
    classe = "antalgique",
    presentations = { { dose = 1, unite = "inh", voies = { "INH" }, label = "MEOPA 15 min au masque" } },
    delai = { INH = 20 }, tau = 300,
    effets = function(niv) return { douleur = -clamp(niv * 3, 0, 3) } end,
    indic = "Douleur aiguë de courte durée (réduction, pose d'attelle).",
    ci = "Pneumothorax, trouble de conscience, traumatisme crânien.",
    ci_blessures = { "pneumothorax_simple", "pneumothorax_ouvert", "pneumothorax_compressif", "tc_grave", "tc_leger", "embolie_gazeuse" },
  },
  midazolam = {
    classe = "benzodiazepine",
    presentations = {
      { dose = 1,  unite = "mg", voies = { "IV", "IO" }, label = "1 mg IV (sédation, titration)" },
      { dose = 5,  unite = "mg", voies = { "IV", "IO", "IN" }, label = "5 mg IV / IN" },
      { dose = 10, unite = "mg", voies = { "IM", "IN" }, label = "10 mg IM / IN (état de mal convulsif)" },
    },
    delai = { IV = 60, IO = 70, IN = 240, IM = 300 }, tau = 1500,
    effets = function(niv, P)
      local n = niv * (1 - (P.antagoniste_bzd or 0))
      return { gcs = -clamp(n * 0.6, 0, 11), fr = -clamp(n * 0.4, 0, 8), tas = -clamp(n * 0.8, 0, 15),
               apnee = n >= 20 and 1 or 0, sed = n >= 8 and 1 or 0 }
    end,
    surdosage = { seuil = 15, texte = "depression_respiratoire" },
    indic = "Convulsions (10 mg IM/IN), sédation après intubation.",
    ci = "Dépression respiratoire. Antidote : flumazénil.",
  },
  flumazenil = {
    classe = "antidote",
    presentations = { { dose = 0.2, unite = "mg", voies = { "IV", "IO" }, label = "0,2 mg IV (titration)" } },
    delai = { IV = 30, IO = 30 }, tau = 1200,
    effets = function() return {} end,
    antagoniste = { cible = "bzd", par_unite = 2.5 },
    indic = "Antagoniste du midazolam.",
  },
  naloxone = {
    classe = "antidote",
    presentations = {
      { dose = 0.04, unite = "mg", voies = { "IV", "IO" }, label = "0,04 mg IV (titration)" },
      { dose = 0.4,  unite = "mg", voies = { "IV", "IM", "IN" }, label = "0,4 mg IV / IM / IN" },
    },
    delai = { IV = 30, IO = 30, IM = 180, IN = 180 }, tau = 1800,
    effets = function() return {} end,
    antagoniste = { cible = "opioide", par_unite = 2.5 },
    indic = "Surdosage en morphine (dépression respiratoire). La douleur revient.",
  },
  osmotherapie = {
    classe = "osmotique",
    presentations = { { dose = 250, unite = "ml", voies = { "IV", "IO" }, label = "Mannitol 20 % 250 ml / NaCl 7,5 %" } },
    delai = { IV = 300, IO = 300 }, tau = 2400,
    effets = function(niv) return { gcs = clamp(niv / 250, 0, 1) } end,
    indic = "Engagement cérébral (mydriase unilatérale, bradycardie, HTA) en attendant la neurochirurgie.",
  },
  hydroxocobalamine = {
    classe = "antidote",
    presentations = { { dose = 5, unite = "g", voies = { "IV", "IO" }, label = "Cyanokit 5 g IV en 15 min" } },
    delai = { IV = 300, IO = 300 }, tau = 7200,
    effets = function() return {} end,
    indic = "Intoxication aux fumées avec signes de gravité (cyanure).",
  },
  salbutamol = {
    classe = "bronchodilatateur",
    presentations = { { dose = 5, unite = "mg", voies = { "INH" }, label = "5 mg en nébulisation" } },
    delai = { INH = 120 }, tau = 1800,
    effets = function(niv) return { spo2 = clamp(niv * 0.6, 0, 3), fc = clamp(niv * 3, 0, 15) } end,
    indic = "Bronchospasme (anaphylaxie, inhalation).",
  },
  corticoides = {
    classe = "corticoide",
    presentations = { { dose = 120, unite = "mg", voies = { "IV", "IM" }, label = "Méthylprednisolone 120 mg IV" } },
    delai = { IV = 1200, IM = 1800 }, tau = 14400,
    effets = function() return {} end,
    indic = "Œdème laryngé, anaphylaxie (prévention de la phase tardive).",
  },
  calcium = {
    classe = "electrolyte",
    presentations = { { dose = 1, unite = "g", voies = { "IV", "IO" }, label = "Chlorure de calcium 1 g IV lente" } },
    delai = { IV = 30, IO = 30 }, tau = 1800,
    effets = function() return {} end,
    indic = "Hyperkaliémie (crush syndrome) : protège le cœur.",
  },
  bicarbonate = {
    classe = "electrolyte",
    presentations = { { dose = 100, unite = "ml", voies = { "IV", "IO" }, label = "Bicarbonate 8,4 % 100 ml" } },
    delai = { IV = 120, IO = 120 }, tau = 1800,
    effets = function() return {} end,
    indic = "Hyperkaliémie, rhabdomyolyse.",
  },
  antibioprophylaxie = {
    classe = "antibiotique",
    presentations = { { dose = 2, unite = "g", voies = { "IV", "IO" }, label = "Amoxicilline-acide clavulanique 2 g IV" } },
    delai = { IV = 1800, IO = 1800 }, tau = 28800,
    effets = function() return {} end,
    indic = "Fracture ouverte, plaie abdominale, éviscération.",
  },
  remplissage = {
    classe = "soluté",
    perfusion = true, volume = true, cristalloide = true,
    presentations = {
      { dose = 250, unite = "ml", voies = { "IV", "IO" }, label = "NaCl 0,9 % 250 ml" },
      { dose = 500, unite = "ml", voies = { "IV", "IO" }, label = "NaCl 0,9 % 500 ml" },
      { dose = 500, unite = "ml", voies = { "IV", "IO" }, label = "Ringer lactate 500 ml" },
    },
    debit = { IV = 1.0, IO = 0.6 }, -- ml/s (500 ml en ~8 min IV)
    delai = { IV = 0, IO = 0 }, tau = 0,
    effets = function() return {} end,
    indic = "Hypovolémie. Hémorragie : petits volumes, objectif TAS 80-90 (hypotension permissive) ; plus de 1,5 L dilue et aggrave le saignement.",
  },
  transfusion = {
    classe = "derive_sanguin",
    perfusion = true, volume = true,
    presentations = {
      { dose = 300, unite = "ml", voies = { "IV", "IO" }, label = "CGR O négatif (1 unité)" },
      { dose = 250, unite = "ml", voies = { "IV", "IO" }, label = "Plasma frais congelé (1 unité)" },
    },
    debit = { IV = 0.8, IO = 0.5 },
    delai = { IV = 0, IO = 0 }, tau = 0,
    effets = function() return {} end,
    indic = "Choc hémorragique sévère : seul remplissage qui transporte l'oxygène.",
  },
}

-- Ordre d'affichage et index réseau
MEDIC.MedicamentIds = {}
for id in pairs(MEDIC.Pharmaco) do MEDIC.MedicamentIds[#MEDIC.MedicamentIds + 1] = id end
table.sort(MEDIC.MedicamentIds)
MEDIC.MedicamentIdx = {}
for i, id in ipairs(MEDIC.MedicamentIds) do MEDIC.MedicamentIdx[id] = i end

-- Niveau d'une dose active à l'instant t
function MEDIC.NiveauDose(d, now)
  local M = MEDIC.Pharmaco[d.id]
  if M.perfusion and not M.volume then
    -- perfusion continue (PSE) : montée puis plateau tant qu'elle n'est pas arrêtée
    local dt = now - d.t0
    local delai = M.delai[d.voie] or 30
    local n = d.dose * math.min(1, dt / math.max(delai, 1))
    if d.arret then n = n * math.exp(-(now - d.arret) / M.tau) end
    return n
  end
  local dt = now - d.t0
  local delai = (M.delai[d.voie] or 60)
  if dt < delai then return d.dose * (dt / math.max(delai, 1)) end
  if M.tau <= 0 then return 0 end
  return d.dose * math.exp(-(dt - delai) / M.tau)
end
