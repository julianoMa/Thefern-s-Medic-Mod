--[[ Moteur de blessures : données générées. Unités : secondes de jeu, ml/min, deltas sur constantes.
  Effets de traitement : stop_saignement | saignement*X | saignement_interne*X | douleur-N | stabilise (fige les minuteries)
  | ralentit (minuteries x0.5) | accelere (x2) | previent:<complication> | guerison | transforme:<blessure> | rosc:<p>
]]
MEDIC = MEDIC or {}
MEDIC.Data = {
  regles = {
    brulure_couverture_zone = { 0.3, 1.0 },
    perte_plasma_ml_min_par_pct_scb = 2,
    choc_brule_scb_min = 20,
    exposition_repetee_mult = 1.25,
    exposition_repetee_max = 2.0,
    chance_max = 0.95,
    echelle_degats = { 0.5, 2.0 },
    acr_no_flow_deces_s = 600,
    choc_hemorragique_pct = { 15, 30, 40 }
  },
  base = {
    volume_ml = 5000,
    fc = 75,
    tas = 125,
    tad = 75,
    fr = 14,
    spo2 = 98,
    temp = 37.0,
    gcs = 15,
    douleur = 0,
    etco2 = 38
  },
  scb = {
    tete = 7,
    cou = 2,
    thorax = 18,
    abdomen = 13,
    bassin = 6,
    bras = 9,
    jambe = 18
  },
  traitements = {
    compression_manuelle = {
      nom = "Compression manuelle directe",
      niveau = "secouriste",
      type = "geste",
      note = "Temporaire : le soignant ne peut rien faire d'autre"
    },
    pansement_compressif = {
      nom = "Pansement compressif",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    pansement_hemostatique = {
      nom = "Pansement hémostatique (méchage)",
      niveau = "secouriste",
      type = "geste",
      note = "Plaies jonctionnelles et cou"
    },
    garrot = {
      nom = "Garrot tourniquet",
      niveau = "secouriste",
      type = "geste",
      note = "Noter l'heure ; au-delà de 2 h en jeu compressé, risque d'ischémie"
    },
    garrot_jonctionnel = {
      nom = "Garrot jonctionnel",
      niveau = "infirmier",
      type = "geste",
      note = "Aine et aisselle"
    },
    ceinture_pelvienne = {
      nom = "Ceinture pelvienne",
      niveau = "secouriste",
      type = "geste",
      note = "Au niveau des grands trochanters"
    },
    pansement_3_cotes = {
      nom = "Pansement 3 côtés / chest seal à valve",
      niveau = "secouriste",
      type = "geste",
      note = "Un pansement totalement occlusif sans valve peut créer un pneumothorax compressif"
    },
    exsufflation_aiguille = {
      nom = "Exsufflation à l'aiguille",
      niveau = "medecin",
      type = "geste",
      note = "2e espace intercostal ligne médio-claviculaire ou 4-5e ligne axillaire ; 30 % de récidive"
    },
    thoracostomie_doigt = {
      nom = "Thoracostomie au doigt",
      niveau = "medecin",
      type = "geste",
      note = "Patient intubé ventilé"
    },
    drainage_thoracique = {
      nom = "Drainage thoracique",
      niveau = "medecin",
      type = "geste",
      note = "Définitif"
    },
    pericardiocentese = {
      nom = "Péricardiocentèse",
      niveau = "medecin",
      type = "geste",
      note = "Geste de sauvetage, temporaire"
    },
    collier_cervical = {
      nom = "Collier cervical",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    matelas_coquille = {
      nom = "Matelas immobilisateur à dépression",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    attelle = {
      nom = "Attelle (dépression ou rigide)",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    attelle_traction = {
      nom = "Attelle de traction",
      niveau = "infirmier",
      type = "geste",
      note = "Fracture du fémur"
    },
    refroidissement = {
      nom = "Refroidissement à l'eau tempérée 15 min",
      niveau = "secouriste",
      type = "geste",
      note = "Dans les 20 premières minutes ; attention hypothermie si > 20 % SCB"
    },
    lavage_abondant = {
      nom = "Lavage abondant à l'eau 15-20 min",
      niveau = "secouriste",
      type = "geste",
      note = "Brûlure chimique, projection oculaire"
    },
    champ_humide = {
      nom = "Champ stérile humide (ne pas réintégrer)",
      niveau = "secouriste",
      type = "geste",
      note = "Éviscération"
    },
    couverture_survie = {
      nom = "Couverture de survie / réchauffement",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    lva = {
      nom = "Libération des voies aériennes",
      niveau = "secouriste",
      type = "geste",
      note = "Subluxation mandibulaire si trauma"
    },
    aspiration = {
      nom = "Aspiration des mucosités",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    canule_guedel = {
      nom = "Canule oropharyngée",
      niveau = "secouriste",
      type = "geste",
      note = "Patient inconscient"
    },
    pls = {
      nom = "Position latérale de sécurité",
      niveau = "secouriste",
      type = "geste",
      note = "Pas si suspicion rachis sans maintien"
    },
    o2_mhc = {
      nom = "Oxygène au masque haute concentration 15 L/min",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    bavu = {
      nom = "Ventilation au BAVU",
      niveau = "secouriste",
      type = "geste",
      note = "Pression positive : aggrave un pneumothorax"
    },
    iot = {
      nom = "Intubation orotrachéale",
      niveau = "medecin",
      type = "geste",
      note = "Après induction (kétamine ou étomidate + célocurine)"
    },
    cricothyroidotomie = {
      nom = "Cricothyroïdotomie",
      niveau = "medecin",
      type = "geste",
      note = "Échec d'intubation, œdème laryngé"
    },
    mce = {
      nom = "Massage cardiaque externe",
      niveau = "secouriste",
      type = "geste",
      note = "30:2 sans IOT, continu après IOT"
    },
    defibrillation = {
      nom = "Défibrillation (DSA ou manuel)",
      niveau = "secouriste",
      type = "geste",
      note = "Uniquement FV / TV sans pouls"
    },
    vvp = {
      nom = "Voie veineuse périphérique",
      niveau = "infirmier",
      type = "geste",
      note = "Prérequis à tout médicament IV"
    },
    vio = {
      nom = "Voie intra-osseuse",
      niveau = "infirmier",
      type = "geste",
      note = "Si VVP impossible"
    },
    remplissage = {
      nom = "Remplissage cristalloïdes (NaCl 0,9 % / Ringer lactate)",
      niveau = "infirmier",
      type = "medicament",
      note = "Hypotension permissive : TAS cible 80-90, PAM >= 80 si TC"
    },
    transfusion = {
      nom = "Transfusion (CGR / plasma)",
      niveau = "medecin",
      type = "medicament",
      note = "Selon configuration : certains SMUR en emportent"
    },
    decontamination = {
      nom = "Déshabillage / décontamination",
      niveau = "secouriste",
      type = "geste",
      note = ""
    },
    bloc = {
      nom = "Prise en charge hospitalière (bloc / déchocage)",
      niveau = "hopital",
      type = "geste",
      note = "Résolution définitive à l'arrivée à l'hôpital"
    },
    adrenaline = {
      nom = "Adrénaline",
      niveau = "medecin",
      type = "medicament",
      note = "ACR : 1 mg IV/IO toutes les 4 min ; anaphylaxie : 0,5 mg IM"
    },
    amiodarone = {
      nom = "Amiodarone",
      niveau = "medecin",
      type = "medicament",
      note = "FV/TV réfractaire : 300 mg après le 3e choc, 150 mg après le 5e"
    },
    atropine = {
      nom = "Atropine",
      niveau = "medecin",
      type = "medicament",
      note = "Bradycardie : 0,5 mg ; organophosphorés : 2 mg répétés jusqu'à assèchement bronchique"
    },
    pralidoxime = {
      nom = "Pralidoxime",
      niveau = "medecin",
      type = "medicament",
      note = "Neurotoxiques, en plus de l'atropine"
    },
    acide_tranexamique = {
      nom = "Acide tranexamique (Exacyl) 1 g IV",
      niveau = "medecin",
      type = "medicament",
      note = "Dans les 3 h suivant le trauma"
    },
    noradrenaline = {
      nom = "Noradrénaline",
      niveau = "medecin",
      type = "medicament",
      note = "Choc après remplissage, choc neurogénique"
    },
    morphine = {
      nom = "Morphine (titration 2-3 mg)",
      niveau = "medecin",
      type = "medicament",
      note = "Dépresseur respiratoire, hypotension ; antidote naloxone"
    },
    ketamine = {
      nom = "Kétamine",
      niveau = "medecin",
      type = "medicament",
      note = "Analgésie 0,15-0,3 mg/kg ou induction ; respecte l'hémodynamique"
    },
    paracetamol = {
      nom = "Paracétamol 1 g IV",
      niveau = "infirmier",
      type = "medicament",
      note = "Douleur modérée"
    },
    meopa = {
      nom = "MEOPA",
      niveau = "secouriste",
      type = "medicament",
      note = "Douleur modérée ; contre-indiqué si pneumothorax ou TC"
    },
    midazolam = {
      nom = "Midazolam",
      niveau = "medecin",
      type = "medicament",
      note = "Convulsions, sédation"
    },
    osmotherapie = {
      nom = "Osmothérapie (mannitol ou sérum salé hypertonique)",
      niveau = "medecin",
      type = "medicament",
      note = "Signes d'engagement"
    },
    hydroxocobalamine = {
      nom = "Hydroxocobalamine (Cyanokit) 5 g",
      niveau = "medecin",
      type = "medicament",
      note = "Intoxication aux fumées avec signes de gravité"
    },
    salbutamol = {
      nom = "Salbutamol aérosol",
      niveau = "infirmier",
      type = "medicament",
      note = "Bronchospasme"
    },
    corticoides = {
      nom = "Méthylprednisolone",
      niveau = "medecin",
      type = "medicament",
      note = "Anaphylaxie (2e intention), œdème"
    },
    naloxone = {
      nom = "Naloxone",
      niveau = "medecin",
      type = "medicament",
      note = "Surdosage morphinique"
    },
    calcium = {
      nom = "Chlorure / gluconate de calcium",
      niveau = "medecin",
      type = "medicament",
      note = "Hyperkaliémie (crush syndrome)"
    },
    bicarbonate = {
      nom = "Bicarbonate de sodium",
      niveau = "medecin",
      type = "medicament",
      note = "Hyperkaliémie, crush syndrome"
    },
    antibioprophylaxie = {
      nom = "Antibioprophylaxie (amoxicilline-acide clavulanique)",
      niveau = "medecin",
      type = "medicament",
      note = "Fracture ouverte, plaie abdominale"
    }
  },
  mecanismes = {
    EXPLOSION = {
      drapeaux = { "DMG_BLAST", "DMG_BLAST_SURFACE", "DMG_MISSILEDEFENSE" },
      degat_ref = 40,
      repartition = {
        thorax = 3,
        abdomen = 2,
        jambe = 3,
        bras = 2,
        tete = 2,
        cou = 1,
        bassin = 1
      },
      nb_zones = { 2, 4 }
    },
    BALLE = {
      drapeaux = { "DMG_BULLET", "DMG_SNIPER", "DMG_BUCKSHOT", "DMG_AIRBOAT", "DMG_NEVERGIB" },
      degat_ref = 25,
      repartition = {
        thorax = 3,
        abdomen = 2,
        bras = 2,
        jambe = 2,
        tete = 1
      },
      nb_zones = { 1, 1 }
    },
    ELECTRIQUE = {
      drapeaux = { "DMG_SHOCK" },
      degat_ref = 20,
      repartition = {
        bras = 1
      },
      nb_zones = { 1, 1 }
    },
    ARME_BLANCHE = {
      drapeaux = { "DMG_SLASH" },
      degat_ref = 20,
      repartition = {
        bras = 3,
        thorax = 2,
        abdomen = 2,
        tete = 1,
        cou = 1,
        jambe = 1
      },
      nb_zones = { 1, 1 }
    },
    BRULURE = {
      drapeaux = { "DMG_BURN", "DMG_SLOWBURN", "DMG_PLASMA", "DMG_ENERGYBEAM" },
      degat_ref = 15,
      repartition = {
        jambe = 3,
        bras = 2,
        thorax = 2,
        abdomen = 1,
        tete = 1
      },
      nb_zones = { 1, 3 }
    },
    CHIMIQUE = {
      drapeaux = { "DMG_ACID" },
      degat_ref = 15,
      repartition = {
        bras = 2,
        tete = 1,
        thorax = 1,
        jambe = 1
      },
      nb_zones = { 1, 2 }
    },
    VEHICULE = {
      drapeaux = { "DMG_VEHICLE" },
      degat_ref = 40,
      repartition = {
        jambe = 4,
        bassin = 3,
        thorax = 3,
        tete = 3,
        abdomen = 2,
        bras = 2,
        cou = 1
      },
      nb_zones = { 2, 4 }
    },
    CHUTE = {
      drapeaux = { "DMG_FALL" },
      degat_ref = 40,
      repartition = {
        jambe = 1
      },
      nb_zones = { 1, 1 }
    },
    ECRASEMENT = {
      drapeaux = { "DMG_CRUSH" },
      degat_ref = 30,
      repartition = {
        thorax = 2,
        jambe = 2,
        bras = 2,
        bassin = 1,
        tete = 1
      },
      nb_zones = { 1, 2 }
    },
    CONTONDANT = {
      drapeaux = { "DMG_CLUB", "DMG_PHYSGUN", "DMG_GENERIC" },
      degat_ref = 20,
      repartition = {
        tete = 3,
        thorax = 2,
        bras = 2,
        abdomen = 1,
        jambe = 1
      },
      nb_zones = { 1, 1 }
    },
    NOYADE = {
      drapeaux = { "DMG_DROWN" },
      degat_ref = 10,
      repartition = {},
      nb_zones = { 0, 0 }
    },
    NEUROTOXIQUE = {
      drapeaux = { "DMG_NERVEGAS" },
      degat_ref = 10,
      repartition = {},
      nb_zones = { 0, 0 }
    },
    TOXIQUE = {
      drapeaux = { "DMG_POISON", "DMG_PARALYZE" },
      degat_ref = 10,
      repartition = {},
      nb_zones = { 0, 0 }
    },
    SONIQUE = {
      drapeaux = { "DMG_SONIC" },
      degat_ref = 20,
      repartition = {},
      nb_zones = { 0, 0 }
    },
    RADIATION = {
      drapeaux = { "DMG_RADIATION" },
      degat_ref = 10,
      repartition = {},
      nb_zones = { 0, 0 }
    }
  },
  ignores = { "DMG_PREVENT_PHYSICS_FORCE", "DMG_ALWAYSGIB", "DMG_DROWNRECOVER", "DMG_REMOVENORAGDOLL", "DMG_DISSOLVE", "DMG_DIRECT" },
  chute_seuils = {
    {
      zone = "jambe",
      degat_min = 0,
      chance = 1.0
    },
    {
      zone = "bassin",
      degat_min = 40,
      chance = 0.6
    },
    {
      zone = "abdomen",
      degat_min = 45,
      chance = 0.4
    },
    {
      zone = "thorax",
      degat_min = 50,
      chance = 0.4
    },
    {
      zone = "tete",
      degat_min = 50,
      chance = 0.4
    },
    {
      zone = "cou",
      degat_min = 60,
      chance = 0.3
    },
    {
      zone = "bras",
      degat_min = 30,
      chance = 0.3
    }
  },
  blessures = {
    plaie_superficielle = {
      nom = "Plaie superficielle",
      gravite = 1,
      saignement = 5,
      saignement_interne = 0,
      douleur = 2,
      effets = {},
      signes = { "Plaie cutanée", "Saignement en nappe" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        }
      },
      flags = {},
      kind = "blessure"
    },
    contusion = {
      nom = "Contusion / hématome",
      gravite = 1,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {},
      signes = { "Ecchymose", "Tuméfaction douloureuse" },
      complications = {},
      traitements = {
        {
          tx = "paracetamol",
          effet = "douleur-2"
        }
      },
      flags = {},
      kind = "blessure"
    },
    plaie_profonde = {
      nom = "Plaie profonde / transfixiante musculaire",
      gravite = 2,
      saignement = 30,
      saignement_interne = 0,
      douleur = 5,
      effets = {
        fc = 5
      },
      signes = { "Orifice d'entrée (et de sortie)", "Saignement veineux" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        },
        {
          tx = "compression_manuelle",
          effet = "saignement*0.2"
        }
      },
      flags = {},
      kind = "blessure"
    },
    hemorragie_arterielle = {
      nom = "Hémorragie artérielle de membre",
      gravite = 4,
      saignement = 250,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        fc = 10
      },
      signes = { "Saignement pulsatile en jet", "Pâleur" },
      complications = {},
      traitements = {
        {
          tx = "garrot",
          effet = "stop_saignement"
        },
        {
          tx = "pansement_hemostatique",
          effet = "saignement*0.15"
        },
        {
          tx = "pansement_compressif",
          effet = "saignement*0.3"
        },
        {
          tx = "compression_manuelle",
          effet = "saignement*0.2"
        }
      },
      flags = { "membre_inutilisable" },
      kind = "blessure"
    },
    hemorragie_veineuse = {
      nom = "Hémorragie veineuse de membre",
      gravite = 3,
      saignement = 80,
      saignement_interne = 0,
      douleur = 5,
      effets = {
        fc = 5
      },
      signes = { "Saignement continu sombre abondant" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        },
        {
          tx = "compression_manuelle",
          effet = "saignement*0.2"
        }
      },
      flags = {},
      kind = "blessure"
    },
    lesion_vasculaire_jonctionnelle = {
      nom = "Plaie vasculaire jonctionnelle (aine, aisselle)",
      gravite = 5,
      saignement = 300,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        fc = 15
      },
      signes = { "Saignement massif à la racine du membre", "Garrot de membre impossible" },
      complications = {},
      traitements = {
        {
          tx = "garrot_jonctionnel",
          effet = "stop_saignement"
        },
        {
          tx = "pansement_hemostatique",
          effet = "saignement*0.2"
        },
        {
          tx = "compression_manuelle",
          effet = "saignement*0.3"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    fracture_fermee = {
      nom = "Fracture fermée de membre",
      gravite = 2,
      saignement = 0,
      saignement_interne = 10,
      douleur = 7,
      effets = {
        fc = 8
      },
      signes = { "Déformation", "Impotence fonctionnelle", "Douleur exquise" },
      complications = {
        {
          id = "syndrome_compartimental",
          chance = 0.08,
          delai = { 480, 900 }
        }
      },
      traitements = {
        {
          tx = "attelle",
          effet = "saignement_interne*0;douleur-3;stabilise"
        }
      },
      flags = { "boiterie_ou_arme_impossible" },
      kind = "blessure"
    },
    fracture_ouverte = {
      nom = "Fracture ouverte de membre",
      gravite = 3,
      saignement = 40,
      saignement_interne = 15,
      douleur = 8,
      effets = {
        fc = 10
      },
      signes = { "Os visible ou plaie en regard de la déformation", "Impotence" },
      complications = {
        {
          id = "syndrome_compartimental",
          chance = 0.06,
          delai = { 480, 900 }
        }
      },
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        },
        {
          tx = "attelle",
          effet = "saignement_interne*0;douleur-3;stabilise"
        },
        {
          tx = "antibioprophylaxie",
          effet = "note"
        }
      },
      flags = { "boiterie_ou_arme_impossible" },
      kind = "blessure"
    },
    fracture_femur = {
      nom = "Fracture du fémur",
      gravite = 3,
      saignement = 0,
      saignement_interne = 50,
      douleur = 8,
      effets = {
        fc = 12
      },
      signes = { "Raccourcissement et rotation externe", "Cuisse tuméfiée" },
      complications = {
        {
          id = "embolie_graisseuse",
          chance = 0.04,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "attelle_traction",
          effet = "saignement_interne*0.2;douleur-4;stabilise"
        },
        {
          tx = "attelle",
          effet = "saignement_interne*0.5;douleur-2"
        }
      },
      flags = { "boiterie_ou_arme_impossible" },
      kind = "blessure"
    },
    luxation = {
      nom = "Luxation articulaire",
      gravite = 2,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {},
      signes = { "Déformation articulaire", "Blocage" },
      complications = {},
      traitements = {
        {
          tx = "attelle",
          effet = "douleur-3"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "boiterie_ou_arme_impossible" },
      kind = "blessure"
    },
    entorse = {
      nom = "Entorse",
      gravite = 1,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {},
      signes = { "Gonflement articulaire", "Appui douloureux" },
      complications = {},
      traitements = {
        {
          tx = "attelle",
          effet = "douleur-2"
        }
      },
      flags = { "boiterie" },
      kind = "blessure"
    },
    lesion_nerveuse = {
      nom = "Section nerveuse / tendineuse",
      gravite = 2,
      saignement = 10,
      saignement_interne = 0,
      douleur = 5,
      effets = {},
      signes = { "Déficit moteur ou sensitif en aval" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "membre_inutilisable" },
      kind = "blessure"
    },
    ecrasement_membre = {
      nom = "Écrasement prolongé de membre",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 8,
      effets = {
        fc = 10
      },
      signes = { "Membre froid, tendu", "Peau marbrée" },
      complications = {
        {
          id = "crush_syndrome",
          chance = 0.35,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "previent:crush_syndrome"
        },
        {
          tx = "garrot",
          effet = "previent:crush_syndrome"
        }
      },
      flags = {},
      kind = "blessure"
    },
    delabrement_membre = {
      nom = "Délabrement de membre",
      gravite = 4,
      saignement = 150,
      saignement_interne = 0,
      douleur = 9,
      effets = {
        fc = 15
      },
      signes = { "Membre déchiqueté", "Hémorragie mixte" },
      complications = {},
      traitements = {
        {
          tx = "garrot",
          effet = "stop_saignement"
        },
        {
          tx = "attelle",
          effet = "douleur-2"
        }
      },
      flags = { "membre_inutilisable" },
      kind = "blessure"
    },
    amputation = {
      nom = "Amputation traumatique",
      gravite = 5,
      saignement = 350,
      saignement_interne = 0,
      douleur = 9,
      effets = {
        fc = 20
      },
      signes = { "Membre sectionné", "Hémorragie massive" },
      complications = {},
      traitements = {
        {
          tx = "garrot",
          effet = "stop_saignement"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "membre_inutilisable" },
      kind = "blessure"
    },
    plaie_eclat = {
      nom = "Plaies par éclats",
      gravite = 2,
      saignement = 25,
      saignement_interne = 5,
      douleur = 5,
      effets = {
        fc = 5
      },
      signes = { "Multiples petits orifices", "Corps étrangers" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        }
      },
      flags = {},
      kind = "blessure"
    },
    plaie_cuir_chevelu = {
      nom = "Plaie du cuir chevelu",
      gravite = 2,
      saignement = 40,
      saignement_interne = 0,
      douleur = 4,
      effets = {},
      signes = { "Saignement abondant du scalp" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        }
      },
      flags = {},
      kind = "blessure"
    },
    tc_leger = {
      nom = "Traumatisme crânien léger (commotion)",
      gravite = 2,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {
        gcs = -1
      },
      signes = { "Perte de connaissance brève", "Céphalées", "Vomissements", "Amnésie des faits" },
      complications = {
        {
          id = "hematome_extradural",
          chance = 0.05,
          delai = { 300, 900 }
        },
        {
          id = "hematome_sous_dural",
          chance = 0.04,
          delai = { 600, 1500 }
        }
      },
      traitements = {
        {
          tx = "paracetamol",
          effet = "douleur-2"
        }
      },
      flags = { "vision_floue" },
      kind = "blessure"
    },
    tc_grave = {
      nom = "Traumatisme crânien grave",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {
        gcs = -6,
        fr = -2
      },
      signes = { "GCS <= 8", "Mydriase possible", "Vomissements" },
      complications = {
        {
          id = "hematome_extradural",
          chance = 0.15,
          delai = { 180, 600 }
        },
        {
          id = "hematome_sous_dural",
          chance = 0.15,
          delai = { 300, 900 }
        },
        {
          id = "convulsions",
          chance = 0.15,
          delai = { 60, 600 }
        },
        {
          id = "obstruction_va",
          chance = 0.3,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:obstruction_va"
        },
        {
          tx = "canule_guedel",
          effet = "previent:obstruction_va"
        }
      },
      flags = { "inconscient" },
      kind = "blessure"
    },
    fracture_crane = {
      nom = "Fracture du crâne",
      gravite = 3,
      saignement = 20,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        gcs = -2
      },
      signes = { "Otorragie / rhinorrhée", "Hématome en lunettes (tardif)", "Embarrure" },
      complications = {
        {
          id = "hematome_extradural",
          chance = 0.2,
          delai = { 180, 600 }
        },
        {
          id = "convulsions",
          chance = 0.05,
          delai = { 120, 600 }
        }
      },
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        }
      },
      flags = {},
      kind = "blessure"
    },
    lesion_cerebrale_majeure = {
      nom = "Plaie cranio-cérébrale par projectile",
      gravite = 5,
      saignement = 60,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        gcs = -12,
        fr = -8
      },
      signes = { "GCS 3", "Mydriase bilatérale", "Issue de matière cérébrale" },
      complications = {
        {
          id = "arret_respiratoire",
          chance = 0.7,
          delai = { 15, 90 }
        },
        {
          id = "acr_aesp",
          chance = 0.4,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:arret_respiratoire"
        }
      },
      flags = { "inconscient" },
      kind = "blessure"
    },
    trauma_facial = {
      nom = "Fracture faciale / mandibulaire",
      gravite = 3,
      saignement = 30,
      saignement_interne = 0,
      douleur = 7,
      effets = {},
      signes = { "Déformation du visage", "Saignement dans la bouche", "Malocclusion" },
      complications = {
        {
          id = "obstruction_va",
          chance = 0.25,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "aspiration",
          effet = "previent:obstruction_va"
        },
        {
          tx = "pls",
          effet = "previent:obstruction_va"
        }
      },
      flags = {},
      kind = "blessure"
    },
    plaie_face = {
      nom = "Plaie de la face",
      gravite = 2,
      saignement = 20,
      saignement_interne = 0,
      douleur = 4,
      effets = {},
      signes = { "Plaie du visage" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        }
      },
      flags = {},
      kind = "blessure"
    },
    trauma_oculaire = {
      nom = "Traumatisme oculaire",
      gravite = 2,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {},
      signes = { "Baisse d'acuité", "Œil rouge ou plaie du globe" },
      complications = {},
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "note:pansement occlusif des deux yeux sans compression"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "vision_floue" },
      kind = "blessure"
    },
    rupture_tympan = {
      nom = "Rupture tympanique",
      gravite = 1,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {},
      signes = { "Surdité", "Acouphènes", "Otorragie minime" },
      complications = {},
      traitements = {},
      flags = { "sourd" },
      kind = "blessure"
    },
    brulure_va = {
      nom = "Brûlure des voies aériennes",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        spo2 = -4,
        fr = 4
      },
      signes = { "Suie dans la bouche", "Voix rauque", "Poils du nez brûlés" },
      complications = {
        {
          id = "oedeme_laryngé",
          chance = 0.5,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:oedeme_laryngé"
        },
        {
          tx = "o2_mhc",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "blessure"
    },
    inhalation_fumees = {
      nom = "Intoxication aux fumées (CO / cyanure)",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        gcs = -2,
        fc = 15
      },
      signes = { "SpO2 faussement normale (CO)", "Céphalées, confusion", "Suie" },
      complications = {
        {
          id = "intox_cyanure_grave",
          chance = 0.25,
          delai = { 120, 480 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit;guerison_lente"
        },
        {
          tx = "hydroxocobalamine",
          effet = "previent:intox_cyanure_grave"
        }
      },
      flags = {},
      kind = "blessure"
    },
    plaie_vasculaire_cou = {
      nom = "Plaie vasculaire du cou (carotide / jugulaire)",
      gravite = 5,
      saignement = 300,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        fc = 20
      },
      signes = { "Saignement massif cervical", "Hématome cervical expansif" },
      complications = {
        {
          id = "embolie_gazeuse",
          chance = 0.1,
          delai = { 10, 60 }
        },
        {
          id = "obstruction_va",
          chance = 0.2,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "compression_manuelle",
          effet = "saignement*0.2"
        },
        {
          tx = "pansement_hemostatique",
          effet = "saignement*0.2"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure",
      desc = "Jamais de garrot au cou."
    },
    plaie_trachee = {
      nom = "Plaie trachéo-laryngée",
      gravite = 4,
      saignement = 20,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        spo2 = -8,
        fr = 6
      },
      signes = { "Plaie soufflante cervicale", "Emphysème sous-cutané", "Dysphonie" },
      complications = {
        {
          id = "obstruction_va",
          chance = 0.4,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:obstruction_va"
        },
        {
          tx = "cricothyroidotomie",
          effet = "previent:obstruction_va"
        }
      },
      flags = {},
      kind = "blessure"
    },
    fracture_larynx = {
      nom = "Fracture du larynx",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        spo2 = -6,
        fr = 6
      },
      signes = { "Stridor", "Voix rauque", "Emphysème cervical" },
      complications = {
        {
          id = "obstruction_va",
          chance = 0.5,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:obstruction_va"
        },
        {
          tx = "cricothyroidotomie",
          effet = "previent:obstruction_va"
        }
      },
      flags = {},
      kind = "blessure"
    },
    rachis_cervical = {
      nom = "Lésion du rachis cervical",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {},
      signes = { "Douleur cervicale", "Déficit sensitivo-moteur des 4 membres", "Priapisme" },
      complications = {
        {
          id = "choc_neurogenique",
          chance = 0.4,
          delai = { 30, 180 }
        },
        {
          id = "aggravation_medullaire",
          chance = 0.3,
          delai = { 60, 600 }
        }
      },
      traitements = {
        {
          tx = "collier_cervical",
          effet = "previent:aggravation_medullaire"
        },
        {
          tx = "matelas_coquille",
          effet = "previent:aggravation_medullaire"
        }
      },
      flags = { "paralysie_possible" },
      kind = "blessure"
    },
    fracture_cotes = {
      nom = "Fractures de côtes",
      gravite = 2,
      saignement = 0,
      saignement_interne = 5,
      douleur = 7,
      effets = {
        fr = 4,
        spo2 = -2
      },
      signes = { "Douleur à l'inspiration", "Crépitation osseuse" },
      complications = {
        {
          id = "pneumothorax_simple",
          chance = 0.12,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "ketamine",
          effet = "douleur-4"
        },
        {
          tx = "morphine",
          effet = "douleur-5"
        },
        {
          tx = "paracetamol",
          effet = "douleur-2"
        }
      },
      flags = {},
      kind = "blessure"
    },
    volet_costal = {
      nom = "Volet costal",
      gravite = 4,
      saignement = 0,
      saignement_interne = 10,
      douleur = 8,
      effets = {
        fr = 10,
        spo2 = -10,
        fc = 15
      },
      signes = { "Respiration paradoxale", "Détresse respiratoire" },
      complications = {
        {
          id = "pneumothorax_simple",
          chance = 0.3,
          delai = { 60, 240 }
        },
        {
          id = "hypoxie_grave",
          chance = 0.4,
          delai = { 180, 600 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+6"
        },
        {
          tx = "iot",
          effet = "previent:hypoxie_grave"
        },
        {
          tx = "ketamine",
          effet = "douleur-4"
        }
      },
      flags = {},
      kind = "blessure"
    },
    contusion_pulmonaire = {
      nom = "Contusion pulmonaire",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {
        spo2 = -6,
        fr = 5
      },
      signes = { "Hypoxie d'aggravation progressive", "Hémoptysie possible" },
      complications = {
        {
          id = "hypoxie_grave",
          chance = 0.25,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+5;previent:hypoxie_grave"
        }
      },
      flags = {},
      kind = "blessure"
    },
    pneumothorax_simple = {
      nom = "Pneumothorax",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 5,
      effets = {
        spo2 = -6,
        fr = 6,
        fc = 10
      },
      signes = { "Murmure vésiculaire diminué d'un côté", "Tympanisme", "Douleur thoracique" },
      complications = {
        {
          id = "pneumothorax_compressif",
          chance = 0.4,
          delai = { 90, 300 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+4"
        },
        {
          tx = "exsufflation_aiguille",
          effet = "guerison"
        },
        {
          tx = "drainage_thoracique",
          effet = "guerison"
        },
        {
          tx = "bavu",
          effet = "accelere"
        },
        {
          tx = "iot",
          effet = "accelere"
        }
      },
      flags = {},
      kind = "blessure",
      desc = "Toute ventilation en pression positive accélère le passage au pneumothorax compressif."
    },
    pneumothorax_ouvert = {
      nom = "Plaie thoracique soufflante",
      gravite = 4,
      saignement = 20,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        spo2 = -10,
        fr = 8,
        fc = 15
      },
      signes = { "Plaie qui aspire et bulle à chaque inspiration" },
      complications = {
        {
          id = "pneumothorax_compressif",
          chance = 0.45,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "pansement_3_cotes",
          effet = "transforme:pneumothorax_simple"
        },
        {
          tx = "o2_mhc",
          effet = "spo2+4"
        }
      },
      flags = {},
      kind = "blessure"
    },
    hemothorax = {
      nom = "Hémothorax",
      gravite = 4,
      saignement = 0,
      saignement_interne = 100,
      douleur = 6,
      effets = {
        spo2 = -6,
        fr = 6,
        fc = 15
      },
      signes = { "Matité", "Murmure vésiculaire diminué", "Choc" },
      complications = {
        {
          id = "hemothorax_massif",
          chance = 0.25,
          delai = { 120, 420 }
        }
      },
      traitements = {
        {
          tx = "drainage_thoracique",
          effet = "saignement_interne*0.5"
        },
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.7"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    plaie_cardiaque = {
      nom = "Plaie du cœur",
      gravite = 5,
      saignement = 10,
      saignement_interne = 150,
      douleur = 6,
      effets = {
        fc = 25,
        tas = -20
      },
      signes = { "Plaie précordiale", "Choc profond" },
      complications = {
        {
          id = "tamponnade",
          chance = 0.6,
          delai = { 30, 180 }
        },
        {
          id = "acr_aesp",
          chance = 0.3,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "pericardiocentese",
          effet = "previent:tamponnade"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    contusion_myocardique = {
      nom = "Contusion myocardique",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {
        fc = 20
      },
      signes = { "Douleur thoracique", "Extrasystoles au scope" },
      complications = {
        {
          id = "acr_fv",
          chance = 0.1,
          delai = { 30, 600 }
        }
      },
      traitements = {
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    commotio_cordis = {
      nom = "Commotio cordis",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {},
      signes = { "Effondrement immédiat après un choc précordial" },
      complications = {
        {
          id = "acr_fv",
          chance = 1.0,
          delai = { 0, 2 }
        }
      },
      traitements = {},
      flags = {},
      kind = "blessure"
    },
    asphyxie_traumatique = {
      nom = "Asphyxie traumatique (compression thoracique)",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        spo2 = -15,
        fr = 8
      },
      signes = { "Cyanose cervico-faciale", "Pétéchies du visage", "Hémorragies conjonctivales" },
      complications = {
        {
          id = "hypoxie_grave",
          chance = 0.4,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+8;previent:hypoxie_grave"
        }
      },
      flags = {},
      kind = "blessure"
    },
    poumon_blast = {
      nom = "Blast pulmonaire",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {
        spo2 = -12,
        fr = 10,
        fc = 10
      },
      signes = { "Hémoptysie", "Détresse respiratoire retardée" },
      complications = {
        {
          id = "pneumothorax_simple",
          chance = 0.2,
          delai = { 60, 300 }
        },
        {
          id = "embolie_gazeuse",
          chance = 0.08,
          delai = { 60, 300 }
        },
        {
          id = "hypoxie_grave",
          chance = 0.3,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+6"
        },
        {
          tx = "bavu",
          effet = "accelere"
        },
        {
          tx = "iot",
          effet = "previent:hypoxie_grave"
        }
      },
      flags = {},
      kind = "blessure"
    },
    rupture_aortique = {
      nom = "Rupture de l'isthme aortique",
      gravite = 5,
      saignement = 0,
      saignement_interne = 200,
      douleur = 6,
      effets = {
        fc = 25,
        tas = -30
      },
      signes = { "Douleur thoracique dorsale", "Asymétrie tensionnelle" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.6,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "ralentit"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    contusion_abdominale = {
      nom = "Contusion abdominale",
      gravite = 2,
      saignement = 0,
      saignement_interne = 0,
      douleur = 5,
      effets = {},
      signes = { "Défense abdominale", "Ecchymose (ceinture)" },
      complications = {
        {
          id = "hemorragie_interne_retardee",
          chance = 0.08,
          delai = { 300, 900 }
        }
      },
      traitements = {},
      flags = {},
      kind = "blessure"
    },
    plaie_abdominale = {
      nom = "Plaie abdominale pénétrante",
      gravite = 3,
      saignement = 20,
      saignement_interne = 30,
      douleur = 6,
      effets = {
        fc = 10
      },
      signes = { "Orifice abdominal", "Défense" },
      complications = {
        {
          id = "choc_septique",
          chance = 0.1,
          delai = { 900, 1800 }
        }
      },
      traitements = {
        {
          tx = "pansement_compressif",
          effet = "stop_saignement"
        },
        {
          tx = "antibioprophylaxie",
          effet = "previent:choc_septique"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    evisceration = {
      nom = "Éviscération",
      gravite = 3,
      saignement = 10,
      saignement_interne = 10,
      douleur = 7,
      effets = {
        fc = 10
      },
      signes = { "Anses intestinales extériorisées" },
      complications = {
        {
          id = "choc_septique",
          chance = 0.15,
          delai = { 900, 1800 }
        }
      },
      traitements = {
        {
          tx = "champ_humide",
          effet = "previent:choc_septique;stabilise"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    lesion_foie = {
      nom = "Lésion du foie",
      gravite = 4,
      saignement = 0,
      saignement_interne = 120,
      douleur = 6,
      effets = {
        fc = 15
      },
      signes = { "Douleur hypocondre droit", "Choc" },
      complications = {},
      traitements = {
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.7"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    lesion_rate = {
      nom = "Lésion de la rate",
      gravite = 4,
      saignement = 0,
      saignement_interne = 100,
      douleur = 6,
      effets = {
        fc = 15
      },
      signes = { "Douleur hypocondre gauche irradiant à l'épaule" },
      complications = {},
      traitements = {
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.7"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    lesion_rein = {
      nom = "Lésion du rein",
      gravite = 3,
      saignement = 0,
      saignement_interne = 40,
      douleur = 6,
      effets = {
        fc = 8
      },
      signes = { "Douleur lombaire", "Hématurie" },
      complications = {},
      traitements = {
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    perforation_digestive = {
      nom = "Perforation digestive",
      gravite = 3,
      saignement = 0,
      saignement_interne = 10,
      douleur = 6,
      effets = {},
      signes = { "Douleur abdominale croissante", "Ventre de bois (tardif)" },
      complications = {
        {
          id = "choc_septique",
          chance = 0.25,
          delai = { 900, 1800 }
        }
      },
      traitements = {
        {
          tx = "antibioprophylaxie",
          effet = "previent:choc_septique"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    hemorragie_gros_vaisseaux = {
      nom = "Plaie de l'aorte / veine cave",
      gravite = 5,
      saignement = 0,
      saignement_interne = 350,
      douleur = 6,
      effets = {
        fc = 30,
        tas = -30
      },
      signes = { "Choc foudroyant", "Abdomen qui se distend" },
      complications = {},
      traitements = {
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.8"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    fracture_bassin_stable = {
      nom = "Fracture du bassin stable",
      gravite = 3,
      saignement = 0,
      saignement_interne = 20,
      douleur = 8,
      effets = {
        fc = 10
      },
      signes = { "Douleur pelvienne", "Impotence" },
      complications = {},
      traitements = {
        {
          tx = "matelas_coquille",
          effet = "douleur-2;stabilise"
        }
      },
      flags = { "boiterie" },
      kind = "blessure"
    },
    fracture_bassin_instable = {
      nom = "Fracture du bassin instable (open book)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 150,
      douleur = 9,
      effets = {
        fc = 20
      },
      signes = { "Instabilité pelvienne (ne pas rechercher)", "Hématome périnéal", "Choc" },
      complications = {},
      traitements = {
        {
          tx = "ceinture_pelvienne",
          effet = "saignement_interne*0.3"
        },
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.8"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "immobile" },
      kind = "blessure"
    },
    lesion_vessie = {
      nom = "Lésion vésicale / urétrale",
      gravite = 3,
      saignement = 0,
      saignement_interne = 15,
      douleur = 6,
      effets = {},
      signes = { "Urétrorragie", "Globe vésical" },
      complications = {},
      traitements = {
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "blessure"
    },
    rachis_dorsolombaire = {
      nom = "Lésion du rachis dorso-lombaire",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {},
      signes = { "Douleur rachidienne", "Déficit des membres inférieurs" },
      complications = {
        {
          id = "aggravation_medullaire",
          chance = 0.25,
          delai = { 60, 600 }
        }
      },
      traitements = {
        {
          tx = "matelas_coquille",
          effet = "previent:aggravation_medullaire"
        }
      },
      flags = { "paralysie_possible" },
      kind = "blessure"
    },
    brulure_1 = {
      nom = "Brûlure du 1er degré",
      gravite = 1,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {},
      signes = { "Rougeur douloureuse sans phlyctène" },
      complications = {},
      traitements = {
        {
          tx = "refroidissement",
          effet = "douleur-2"
        }
      },
      flags = {},
      kind = "blessure",
      desc = "Ne compte pas dans la surface brûlée."
    },
    brulure_2s = {
      nom = "Brûlure du 2e degré superficiel",
      gravite = 2,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {},
      signes = { "Phlyctènes", "Fond rouge très douloureux" },
      complications = {
        {
          id = "choc_brule",
          chance = 1.0,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "refroidissement",
          effet = "douleur-3;stabilise"
        },
        {
          tx = "remplissage",
          effet = "previent:choc_brule"
        },
        {
          tx = "morphine",
          effet = "douleur-5"
        }
      },
      flags = { "surface_brulee" },
      kind = "blessure"
    },
    brulure_2p = {
      nom = "Brûlure du 2e degré profond",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 5,
      effets = {},
      signes = { "Phlyctènes, fond blanc rosé", "Sensibilité diminuée" },
      complications = {
        {
          id = "choc_brule",
          chance = 1.0,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "refroidissement",
          effet = "stabilise"
        },
        {
          tx = "remplissage",
          effet = "previent:choc_brule"
        },
        {
          tx = "morphine",
          effet = "douleur-5"
        }
      },
      flags = { "surface_brulee" },
      kind = "blessure"
    },
    brulure_3 = {
      nom = "Brûlure du 3e degré",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 2,
      effets = {},
      signes = { "Peau cartonnée blanche ou noire, insensible" },
      complications = {
        {
          id = "choc_brule",
          chance = 1.0,
          delai = { 600, 1200 }
        },
        {
          id = "compartiment_brule",
          chance = 0.3,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "previent:choc_brule"
        },
        {
          tx = "bloc",
          effet = "previent:compartiment_brule"
        }
      },
      flags = { "surface_brulee" },
      kind = "blessure"
    },
    brulure_chimique = {
      nom = "Brûlure chimique",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {},
      signes = { "Lésion qui s'étend tant que le produit reste" },
      complications = {
        {
          id = "brulure_2p",
          chance = 0.6,
          delai = { 60, 180 }
        }
      },
      traitements = {
        {
          tx = "decontamination",
          effet = "previent:brulure_2p"
        },
        {
          tx = "lavage_abondant",
          effet = "previent:brulure_2p;douleur-2"
        }
      },
      flags = {},
      kind = "blessure"
    },
    brulure_oculaire_chimique = {
      nom = "Projection chimique oculaire",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 8,
      effets = {},
      signes = { "Œil rouge douloureux", "Larmoiement" },
      complications = {},
      traitements = {
        {
          tx = "lavage_abondant",
          effet = "guerison"
        }
      },
      flags = { "vision_floue" },
      kind = "blessure"
    },
    brulure_electrique = {
      nom = "Brûlure électrique (entrée / sortie)",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 5,
      effets = {},
      signes = { "Petites lésions d'entrée et de sortie", "Lésions profondes sous-estimées" },
      complications = {
        {
          id = "rhabdomyolyse",
          chance = 0.2,
          delai = { 900, 1800 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "previent:rhabdomyolyse"
        }
      },
      flags = {},
      kind = "blessure"
    },
    electrisation = {
      nom = "Électrisation",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {
        fc = 15
      },
      signes = { "Tétanisation", "Troubles du rythme au scope" },
      complications = {
        {
          id = "acr_fv",
          chance = 0.12,
          delai = { 0, 30 }
        },
        {
          id = "arret_respiratoire",
          chance = 0.05,
          delai = { 0, 10 }
        }
      },
      traitements = {},
      flags = {},
      kind = "blessure"
    },
    envenimation = {
      nom = "Envenimation / intoxication",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        fc = 15,
        tas = -10
      },
      signes = { "Douleur et œdème local", "Nausées, malaise" },
      complications = {
        {
          id = "anaphylaxie",
          chance = 0.06,
          delai = { 60, 300 }
        },
        {
          id = "detresse_toxique",
          chance = 0.15,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "blessure"
    },
    syndrome_cholinergique = {
      nom = "Syndrome cholinergique (neurotoxique)",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 3,
      effets = {
        fc = -30,
        fr = 8,
        spo2 = -10
      },
      signes = { "Myosis serré", "Hypersécrétion bronchique et salivaire", "Fasciculations, bradycardie" },
      complications = {
        {
          id = "convulsions",
          chance = 0.4,
          delai = { 60, 300 }
        },
        {
          id = "arret_respiratoire",
          chance = 0.35,
          delai = { 120, 600 }
        }
      },
      traitements = {
        {
          tx = "atropine",
          effet = "fc+30;spo2+6;ralentit"
        },
        {
          tx = "pralidoxime",
          effet = "previent:arret_respiratoire"
        },
        {
          tx = "decontamination",
          effet = "stabilise"
        },
        {
          tx = "midazolam",
          effet = "previent:convulsions"
        }
      },
      flags = {},
      kind = "blessure"
    },
    irradiation = {
      nom = "Irradiation aiguë",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 2,
      effets = {},
      signes = { "Nausées, vomissements précoces", "Érythème" },
      complications = {},
      traitements = {
        {
          tx = "decontamination",
          effet = "stabilise"
        }
      },
      flags = {},
      kind = "blessure",
      desc = "Effets graves hors temps de jeu ; surtout une contrainte de décontamination."
    },
    noyade = {
      nom = "Noyade (hypoxie)",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -20,
        fr = 10,
        gcs = -3
      },
      signes = { "Toux, mousse aux lèvres", "Râles crépitants", "Hypothermie" },
      complications = {
        {
          id = "oap_noyade",
          chance = 0.25,
          delai = { 300, 1200 }
        },
        {
          id = "arret_respiratoire",
          chance = 0.25,
          delai = { 30, 180 }
        },
        {
          id = "hypothermie",
          chance = 0.3,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "spo2+10"
        },
        {
          tx = "bavu",
          effet = "previent:arret_respiratoire"
        },
        {
          tx = "couverture_survie",
          effet = "previent:hypothermie"
        }
      },
      flags = {},
      kind = "blessure"
    },
    pneumothorax_compressif = {
      nom = "Pneumothorax compressif",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {
        spo2 = -20,
        fc = 30,
        tas = -40,
        fr = 10
      },
      signes = { "Turgescence jugulaire", "Distension thoracique unilatérale", "Déviation trachéale (tardive)", "Hypotension" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.8,
          delai = { 60, 180 }
        }
      },
      traitements = {
        {
          tx = "exsufflation_aiguille",
          effet = "guerison;recidive:0.3"
        },
        {
          tx = "thoracostomie_doigt",
          effet = "guerison"
        },
        {
          tx = "drainage_thoracique",
          effet = "guerison"
        },
        {
          tx = "bavu",
          effet = "accelere"
        }
      },
      flags = {},
      kind = "complication"
    },
    hemothorax_massif = {
      nom = "Hémothorax massif",
      gravite = 5,
      saignement = 0,
      saignement_interne = 250,
      douleur = 6,
      effets = {
        spo2 = -12,
        tas = -30
      },
      signes = { "Choc", "Matité de tout l'hémithorax" },
      complications = {},
      traitements = {
        {
          tx = "drainage_thoracique",
          effet = "saignement_interne*0.6"
        },
        {
          tx = "transfusion",
          effet = "note"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    tamponnade = {
      nom = "Tamponnade",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        tas = -40,
        fc = 30
      },
      signes = { "Triade de Beck : turgescence jugulaire, hypotension, bruits du cœur assourdis", "Pouls paradoxal" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.8,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "pericardiocentese",
          effet = "guerison;recidive:0.4"
        },
        {
          tx = "remplissage",
          effet = "ralentit"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    hematome_extradural = {
      nom = "Hématome extradural",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 7,
      effets = {
        gcs = -1
      },
      signes = { "Intervalle libre puis aggravation", "Mydriase homolatérale", "Hémiplégie controlatérale" },
      complications = {
        {
          id = "engagement",
          chance = 0.7,
          delai = { 180, 600 }
        }
      },
      traitements = {
        {
          tx = "osmotherapie",
          effet = "ralentit"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication",
      desc = "Le GCS baisse de 1 point par minute jusqu'à l'engagement."
    },
    hematome_sous_dural = {
      nom = "Hématome sous-dural aigu",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 6,
      effets = {
        gcs = -1
      },
      signes = { "Aggravation neurologique progressive" },
      complications = {
        {
          id = "engagement",
          chance = 0.5,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "osmotherapie",
          effet = "ralentit"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    engagement = {
      nom = "Engagement cérébral",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        gcs = -12,
        fc = -35,
        tas = 40,
        fr = -6
      },
      signes = { "Mydriase aréactive", "Réflexe de Cushing : HTA + bradycardie", "Respiration irrégulière" },
      complications = {
        {
          id = "arret_respiratoire",
          chance = 0.8,
          delai = { 30, 180 }
        }
      },
      traitements = {
        {
          tx = "osmotherapie",
          effet = "ralentit"
        },
        {
          tx = "iot",
          effet = "previent:arret_respiratoire"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    convulsions = {
      nom = "Convulsions",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -15,
        fc = 25,
        gcs = -10
      },
      signes = { "Crise tonico-clonique", "Morsure de langue" },
      complications = {
        {
          id = "obstruction_va",
          chance = 0.3,
          delai = { 30, 120 }
        }
      },
      traitements = {
        {
          tx = "midazolam",
          effet = "guerison"
        },
        {
          tx = "pls",
          effet = "previent:obstruction_va"
        }
      },
      flags = {},
      kind = "complication"
    },
    obstruction_va = {
      nom = "Obstruction des voies aériennes",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -35,
        fr = 15
      },
      signes = { "Ronflement ou stridor", "Tirage", "Cyanose" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.8,
          delai = { 120, 300 }
        }
      },
      traitements = {
        {
          tx = "lva",
          effet = "guerison_si:inconscient"
        },
        {
          tx = "aspiration",
          effet = "guerison"
        },
        {
          tx = "canule_guedel",
          effet = "guerison"
        },
        {
          tx = "iot",
          effet = "guerison"
        },
        {
          tx = "cricothyroidotomie",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    ["oedeme_laryngé"] = {
      nom = "Œdème laryngé (brûlure)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -25,
        fr = 10
      },
      signes = { "Stridor", "Dysphonie croissante" },
      complications = {
        {
          id = "obstruction_va",
          chance = 0.9,
          delai = { 60, 240 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "guerison"
        },
        {
          tx = "cricothyroidotomie",
          effet = "guerison"
        },
        {
          tx = "corticoides",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "complication"
    },
    arret_respiratoire = {
      nom = "Arrêt respiratoire",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        fr = -99,
        spo2 = -50
      },
      signes = { "Pas de mouvement respiratoire", "Pouls présent au début" },
      complications = {
        {
          id = "acr_asystolie",
          chance = 0.9,
          delai = { 120, 300 }
        }
      },
      traitements = {
        {
          tx = "bavu",
          effet = "guerison_tant_que_ventile"
        },
        {
          tx = "iot",
          effet = "guerison_tant_que_ventile"
        }
      },
      flags = {},
      kind = "complication"
    },
    hypoxie_grave = {
      nom = "Hypoxie grave",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -20,
        fc = 20,
        gcs = -3
      },
      signes = { "SpO2 < 85 % sous O2", "Agitation puis somnolence" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.4,
          delai = { 180, 600 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "guerison"
        },
        {
          tx = "o2_mhc",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "complication"
    },
    choc_neurogenique = {
      nom = "Choc neurogénique",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        fc = -30,
        tas = -40
      },
      signes = { "Hypotension + bradycardie", "Peau chaude et rosée sous la lésion" },
      complications = {},
      traitements = {
        {
          tx = "noradrenaline",
          effet = "guerison"
        },
        {
          tx = "atropine",
          effet = "fc+20"
        },
        {
          tx = "remplissage",
          effet = "tas+10"
        }
      },
      flags = {},
      kind = "complication"
    },
    aggravation_medullaire = {
      nom = "Aggravation médullaire (paralysie)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        fr = -4
      },
      signes = { "Paralysie définitive", "Si cervicale haute : arrêt respiratoire" },
      complications = {
        {
          id = "arret_respiratoire",
          chance = 0.25,
          delai = { 10, 60 }
        }
      },
      traitements = {
        {
          tx = "iot",
          effet = "previent:arret_respiratoire"
        }
      },
      flags = { "paralysie" },
      kind = "complication",
      desc = "Déclenchée aussi par chaque déplacement du patient sans collier ni matelas."
    },
    embolie_gazeuse = {
      nom = "Embolie gazeuse",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -20,
        gcs = -6
      },
      signes = { "Collapsus brutal", "Signes neurologiques focaux" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.6,
          delai = { 30, 180 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit"
        },
        {
          tx = "pls",
          effet = "note:décubitus latéral gauche, tête basse"
        }
      },
      flags = {},
      kind = "complication"
    },
    embolie_graisseuse = {
      nom = "Embolie graisseuse",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -15,
        gcs = -3,
        fr = 8
      },
      signes = { "Détresse respiratoire", "Confusion", "Pétéchies" },
      complications = {
        {
          id = "hypoxie_grave",
          chance = 0.4,
          delai = { 120, 600 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit"
        },
        {
          tx = "iot",
          effet = "previent:hypoxie_grave"
        }
      },
      flags = {},
      kind = "complication"
    },
    syndrome_compartimental = {
      nom = "Syndrome des loges",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 9,
      effets = {},
      signes = { "Douleur disproportionnée", "Loge tendue", "Paresthésies" },
      complications = {},
      traitements = {
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = { "membre_inutilisable" },
      kind = "complication"
    },
    crush_syndrome = {
      nom = "Crush syndrome (hyperkaliémie à la levée)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        fc = -20,
        tas = -30
      },
      signes = { "Troubles du rythme à la levée de compression", "Urines foncées" },
      complications = {
        {
          id = "acr_fv",
          chance = 0.5,
          delai = { 0, 60 }
        }
      },
      traitements = {
        {
          tx = "calcium",
          effet = "previent:acr_fv"
        },
        {
          tx = "bicarbonate",
          effet = "ralentit"
        },
        {
          tx = "remplissage",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "complication",
      desc = "Se déclenche quand l'écrasement est levé, pas au moment du dégât."
    },
    choc_brule = {
      nom = "Choc hypovolémique du brûlé",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        fc = 25,
        tas = -30
      },
      signes = { "Tachycardie, hypotension", "Seulement si surface brûlée >= 20 %" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.3,
          delai = { 600, 1200 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication",
      desc = "Perte plasmatique de 2 ml/min par % de surface brûlée (2e et 3e degré)."
    },
    compartiment_brule = {
      nom = "Brûlure circulaire constrictive",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -10
      },
      signes = { "Thorax : ventilation impossible", "Membre : ischémie distale" },
      complications = {},
      traitements = {
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    intox_cyanure_grave = {
      nom = "Intoxication cyanhydrique grave",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        gcs = -8,
        tas = -40,
        fr = -6
      },
      signes = { "Coma", "Collapsus", "Lactates élevés" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.6,
          delai = { 60, 300 }
        }
      },
      traitements = {
        {
          tx = "hydroxocobalamine",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    anaphylaxie = {
      nom = "Choc anaphylactique",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        tas = -50,
        fc = 35,
        spo2 = -15
      },
      signes = { "Urticaire, œdème", "Bronchospasme", "Collapsus" },
      complications = {
        {
          id = "acr_aesp",
          chance = 0.5,
          delai = { 120, 480 }
        }
      },
      traitements = {
        {
          tx = "adrenaline",
          effet = "guerison"
        },
        {
          tx = "remplissage",
          effet = "ralentit"
        },
        {
          tx = "salbutamol",
          effet = "spo2+5"
        },
        {
          tx = "corticoides",
          effet = "note"
        }
      },
      flags = {},
      kind = "complication"
    },
    detresse_toxique = {
      nom = "Détresse respiratoire toxique",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -15,
        fr = 10
      },
      signes = { "Polypnée", "Hypoxie" },
      complications = {
        {
          id = "arret_respiratoire",
          chance = 0.2,
          delai = { 120, 600 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit"
        },
        {
          tx = "iot",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    rhabdomyolyse = {
      nom = "Rhabdomyolyse",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 4,
      effets = {},
      signes = { "Urines rouge foncé", "Douleurs musculaires" },
      complications = {
        {
          id = "acr_fv",
          chance = 0.1,
          delai = { 300, 900 }
        }
      },
      traitements = {
        {
          tx = "remplissage",
          effet = "guerison"
        },
        {
          tx = "bicarbonate",
          effet = "ralentit"
        }
      },
      flags = {},
      kind = "complication"
    },
    oap_noyade = {
      nom = "Œdème pulmonaire secondaire (noyade)",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        spo2 = -15,
        fr = 10
      },
      signes = { "Mousse rosée", "Râles crépitants bilatéraux" },
      complications = {
        {
          id = "hypoxie_grave",
          chance = 0.5,
          delai = { 120, 600 }
        }
      },
      traitements = {
        {
          tx = "o2_mhc",
          effet = "ralentit"
        },
        {
          tx = "iot",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    hypothermie = {
      nom = "Hypothermie",
      gravite = 3,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        temp = -3,
        fc = -10
      },
      signes = { "Frissons puis disparition", "Peau froide" },
      complications = {},
      traitements = {
        {
          tx = "couverture_survie",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication",
      desc = "Aggrave les troubles de coagulation : saignements +20 % sous 35 °C."
    },
    hemorragie_interne_retardee = {
      nom = "Hémorragie interne retardée (rupture secondaire)",
      gravite = 4,
      saignement = 0,
      saignement_interne = 100,
      douleur = 6,
      effets = {
        fc = 15
      },
      signes = { "Aggravation hémodynamique secondaire" },
      complications = {},
      traitements = {
        {
          tx = "acide_tranexamique",
          effet = "saignement_interne*0.7"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    choc_septique = {
      nom = "Choc septique",
      gravite = 4,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        temp = 2,
        fc = 25,
        tas = -30
      },
      signes = { "Fièvre", "Marbrures", "Hypotension" },
      complications = {},
      traitements = {
        {
          tx = "antibioprophylaxie",
          effet = "ralentit"
        },
        {
          tx = "remplissage",
          effet = "tas+15"
        },
        {
          tx = "noradrenaline",
          effet = "tas+25"
        },
        {
          tx = "bloc",
          effet = "guerison"
        }
      },
      flags = {},
      kind = "complication"
    },
    acr_fv = {
      nom = "Arrêt cardiaque en FV / TV sans pouls (choquable)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        rythme = "FV"
      },
      signes = { "Inconscient, ne respire pas, pas de pouls", "Scope : FV ou TV" },
      complications = {
        {
          id = "acr_asystolie",
          chance = 0.5,
          delai = { 240, 600 }
        }
      },
      traitements = {
        {
          tx = "defibrillation",
          effet = "rosc:0.35"
        },
        {
          tx = "mce",
          effet = "ralentit"
        },
        {
          tx = "adrenaline",
          effet = "rosc+0.05 apres 3e choc"
        },
        {
          tx = "amiodarone",
          effet = "rosc+0.10 apres 3e choc"
        }
      },
      flags = { "inconscient" },
      kind = "complication"
    },
    acr_aesp = {
      nom = "Arrêt cardiaque en AESP (non choquable)",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        rythme = "AESP"
      },
      signes = { "Inconscient, pas de pouls", "Scope : rythme organisé sans pouls" },
      complications = {
        {
          id = "acr_asystolie",
          chance = 0.5,
          delai = { 240, 600 }
        }
      },
      traitements = {
        {
          tx = "mce",
          effet = "ralentit"
        },
        {
          tx = "adrenaline",
          effet = "rosc+0.10"
        },
        {
          tx = "bloc",
          effet = "note:traiter la cause (4H-4T) : seule voie de récupération en trauma"
        }
      },
      flags = { "inconscient" },
      kind = "complication"
    },
    acr_asystolie = {
      nom = "Arrêt cardiaque en asystolie",
      gravite = 5,
      saignement = 0,
      saignement_interne = 0,
      douleur = 0,
      effets = {
        rythme = "ASYSTOLIE"
      },
      signes = { "Scope plat (vérifier les électrodes)" },
      complications = {},
      traitements = {
        {
          tx = "mce",
          effet = "ralentit"
        },
        {
          tx = "adrenaline",
          effet = "rosc+0.05"
        }
      },
      flags = { "inconscient" },
      kind = "complication"
    }
  },
  table = {
    BALLE = {
      tete = {
        fallback = "plaie_cuir_chevelu",
        entrees = {
          {
            blessure = "lesion_cerebrale_majeure",
            chance = 0.45,
            degat_min = 20,
            groupe = "cerveau"
          },
          {
            blessure = "fracture_crane",
            chance = 0.3,
            degat_min = 0,
            groupe = "cerveau"
          },
          {
            blessure = "tc_leger",
            chance = 0.25,
            degat_min = 0,
            groupe = "cerveau"
          },
          {
            blessure = "trauma_facial",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "trauma_oculaire",
            chance = 0.08,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      cou = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "plaie_vasculaire_cou",
            chance = 0.3,
            degat_min = 0,
            groupe = "axe"
          },
          {
            blessure = "plaie_trachee",
            chance = 0.15,
            degat_min = 0,
            groupe = "axe"
          },
          {
            blessure = "rachis_cervical",
            chance = 0.08,
            degat_min = 15,
            groupe = nil
          }
        }
      },
      thorax = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "pneumothorax_simple",
            chance = 0.35,
            degat_min = 0,
            groupe = "plevre"
          },
          {
            blessure = "pneumothorax_ouvert",
            chance = 0.15,
            degat_min = 0,
            groupe = "plevre"
          },
          {
            blessure = "hemothorax",
            chance = 0.3,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "fracture_cotes",
            chance = 0.25,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "contusion_pulmonaire",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "plaie_cardiaque",
            chance = 0.06,
            degat_min = 25,
            groupe = nil
          },
          {
            blessure = "rachis_dorsolombaire",
            chance = 0.04,
            degat_min = 20,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "plaie_abdominale",
        entrees = {
          {
            blessure = "perforation_digestive",
            chance = 0.45,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "lesion_foie",
            chance = 0.25,
            degat_min = 0,
            groupe = "organe"
          },
          {
            blessure = "lesion_rate",
            chance = 0.15,
            degat_min = 0,
            groupe = "organe"
          },
          {
            blessure = "lesion_rein",
            chance = 0.1,
            degat_min = 0,
            groupe = "organe"
          },
          {
            blessure = "hemorragie_gros_vaisseaux",
            chance = 0.05,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "rachis_dorsolombaire",
            chance = 0.03,
            degat_min = 20,
            groupe = nil
          }
        }
      },
      bassin = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "fracture_bassin_stable",
            chance = 0.25,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "lesion_vasculaire_jonctionnelle",
            chance = 0.12,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "lesion_vessie",
            chance = 0.1,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      bras = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "hemorragie_arterielle",
            chance = 0.15,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "hemorragie_veineuse",
            chance = 0.25,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "lesion_nerveuse",
            chance = 0.1,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      jambe = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "hemorragie_arterielle",
            chance = 0.18,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "hemorragie_veineuse",
            chance = 0.25,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.15,
            degat_min = 0,
            groupe = "os"
          },
          {
            blessure = "fracture_femur",
            chance = 0.08,
            degat_min = 15,
            groupe = "os"
          },
          {
            blessure = "lesion_nerveuse",
            chance = 0.08,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    ARME_BLANCHE = {
      tete = {
        fallback = "plaie_cuir_chevelu",
        entrees = {
          {
            blessure = "plaie_face",
            chance = 0.4,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "trauma_oculaire",
            chance = 0.08,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      cou = {
        fallback = "plaie_superficielle",
        entrees = {
          {
            blessure = "plaie_vasculaire_cou",
            chance = 0.25,
            degat_min = 10,
            groupe = "axe"
          },
          {
            blessure = "plaie_trachee",
            chance = 0.1,
            degat_min = 10,
            groupe = "axe"
          }
        }
      },
      thorax = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "pneumothorax_simple",
            chance = 0.2,
            degat_min = 10,
            groupe = "plevre"
          },
          {
            blessure = "pneumothorax_ouvert",
            chance = 0.1,
            degat_min = 10,
            groupe = "plevre"
          },
          {
            blessure = "hemothorax",
            chance = 0.15,
            degat_min = 10,
            groupe = nil
          },
          {
            blessure = "plaie_cardiaque",
            chance = 0.04,
            degat_min = 20,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "plaie_abdominale",
        entrees = {
          {
            blessure = "perforation_digestive",
            chance = 0.25,
            degat_min = 10,
            groupe = nil
          },
          {
            blessure = "evisceration",
            chance = 0.1,
            degat_min = 15,
            groupe = nil
          },
          {
            blessure = "lesion_foie",
            chance = 0.1,
            degat_min = 10,
            groupe = "organe"
          },
          {
            blessure = "lesion_rate",
            chance = 0.06,
            degat_min = 10,
            groupe = "organe"
          }
        }
      },
      bassin = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "lesion_vasculaire_jonctionnelle",
            chance = 0.08,
            degat_min = 10,
            groupe = nil
          }
        }
      },
      bras = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "hemorragie_veineuse",
            chance = 0.25,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "hemorragie_arterielle",
            chance = 0.1,
            degat_min = 10,
            groupe = "vaisseau"
          },
          {
            blessure = "lesion_nerveuse",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      jambe = {
        fallback = "plaie_profonde",
        entrees = {
          {
            blessure = "hemorragie_veineuse",
            chance = 0.2,
            degat_min = 0,
            groupe = "vaisseau"
          },
          {
            blessure = "hemorragie_arterielle",
            chance = 0.1,
            degat_min = 10,
            groupe = "vaisseau"
          },
          {
            blessure = "lesion_nerveuse",
            chance = 0.12,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    CONTONDANT = {
      tete = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "tc_leger",
            chance = 0.5,
            degat_min = 0,
            groupe = "crane"
          },
          {
            blessure = "fracture_crane",
            chance = 0.12,
            degat_min = 25,
            groupe = "crane"
          },
          {
            blessure = "tc_grave",
            chance = 0.06,
            degat_min = 35,
            groupe = "crane"
          },
          {
            blessure = "plaie_cuir_chevelu",
            chance = 0.4,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "trauma_facial",
            chance = 0.15,
            degat_min = 15,
            groupe = nil
          },
          {
            blessure = "trauma_oculaire",
            chance = 0.05,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      cou = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_larynx",
            chance = 0.08,
            degat_min = 15,
            groupe = nil
          },
          {
            blessure = "rachis_cervical",
            chance = 0.03,
            degat_min = 25,
            groupe = nil
          }
        }
      },
      thorax = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_cotes",
            chance = 0.35,
            degat_min = 10,
            groupe = nil
          },
          {
            blessure = "pneumothorax_simple",
            chance = 0.06,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "contusion_myocardique",
            chance = 0.05,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "commotio_cordis",
            chance = 0.02,
            degat_min = 10,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "contusion_abdominale",
        entrees = {
          {
            blessure = "lesion_rate",
            chance = 0.08,
            degat_min = 20,
            groupe = "organe"
          },
          {
            blessure = "lesion_foie",
            chance = 0.06,
            degat_min = 20,
            groupe = "organe"
          }
        }
      },
      bassin = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_bassin_stable",
            chance = 0.05,
            degat_min = 30,
            groupe = nil
          }
        }
      },
      bras = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_fermee",
            chance = 0.2,
            degat_min = 10,
            groupe = "os"
          },
          {
            blessure = "luxation",
            chance = 0.05,
            degat_min = 10,
            groupe = "os"
          }
        }
      },
      jambe = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_fermee",
            chance = 0.15,
            degat_min = 15,
            groupe = "os"
          },
          {
            blessure = "luxation",
            chance = 0.05,
            degat_min = 10,
            groupe = "os"
          },
          {
            blessure = "entorse",
            chance = 0.1,
            degat_min = 0,
            groupe = "os"
          }
        }
      }
    },
    ECRASEMENT = {
      tete = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "tc_leger",
            chance = 0.45,
            degat_min = 0,
            groupe = "crane"
          },
          {
            blessure = "fracture_crane",
            chance = 0.25,
            degat_min = 30,
            groupe = "crane"
          },
          {
            blessure = "tc_grave",
            chance = 0.12,
            degat_min = 50,
            groupe = "crane"
          }
        }
      },
      cou = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "rachis_cervical",
            chance = 0.1,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "fracture_larynx",
            chance = 0.08,
            degat_min = 20,
            groupe = nil
          }
        }
      },
      thorax = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_cotes",
            chance = 0.6,
            degat_min = 10,
            groupe = "paroi"
          },
          {
            blessure = "volet_costal",
            chance = 0.2,
            degat_min = 40,
            groupe = "paroi"
          },
          {
            blessure = "asphyxie_traumatique",
            chance = 0.15,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "contusion_pulmonaire",
            chance = 0.3,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "pneumothorax_simple",
            chance = 0.15,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "hemothorax",
            chance = 0.1,
            degat_min = 30,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "contusion_abdominale",
        entrees = {
          {
            blessure = "lesion_rate",
            chance = 0.2,
            degat_min = 25,
            groupe = "organe"
          },
          {
            blessure = "lesion_foie",
            chance = 0.2,
            degat_min = 25,
            groupe = "organe"
          }
        }
      },
      bassin = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_bassin_stable",
            chance = 0.3,
            degat_min = 25,
            groupe = "os"
          },
          {
            blessure = "fracture_bassin_instable",
            chance = 0.2,
            degat_min = 45,
            groupe = "os"
          }
        }
      },
      bras = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "ecrasement_membre",
            chance = 0.5,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "fracture_fermee",
            chance = 0.4,
            degat_min = 15,
            groupe = "os"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.1,
            degat_min = 30,
            groupe = "os"
          }
        }
      },
      jambe = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "ecrasement_membre",
            chance = 0.5,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "fracture_fermee",
            chance = 0.4,
            degat_min = 15,
            groupe = "os"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.1,
            degat_min = 30,
            groupe = "os"
          }
        }
      }
    },
    VEHICULE = {
      tete = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "tc_leger",
            chance = 0.45,
            degat_min = 0,
            groupe = "crane"
          },
          {
            blessure = "fracture_crane",
            chance = 0.15,
            degat_min = 30,
            groupe = "crane"
          },
          {
            blessure = "tc_grave",
            chance = 0.12,
            degat_min = 50,
            groupe = "crane"
          },
          {
            blessure = "plaie_cuir_chevelu",
            chance = 0.3,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      cou = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "rachis_cervical",
            chance = 0.12,
            degat_min = 25,
            groupe = nil
          }
        }
      },
      thorax = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_cotes",
            chance = 0.5,
            degat_min = 10,
            groupe = "paroi"
          },
          {
            blessure = "volet_costal",
            chance = 0.1,
            degat_min = 40,
            groupe = "paroi"
          },
          {
            blessure = "contusion_pulmonaire",
            chance = 0.3,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "pneumothorax_simple",
            chance = 0.2,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "hemothorax",
            chance = 0.12,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "contusion_myocardique",
            chance = 0.08,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "rupture_aortique",
            chance = 0.03,
            degat_min = 60,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "contusion_abdominale",
        entrees = {
          {
            blessure = "lesion_rate",
            chance = 0.2,
            degat_min = 25,
            groupe = "organe"
          },
          {
            blessure = "lesion_foie",
            chance = 0.15,
            degat_min = 25,
            groupe = "organe"
          },
          {
            blessure = "lesion_rein",
            chance = 0.08,
            degat_min = 25,
            groupe = "organe"
          },
          {
            blessure = "rachis_dorsolombaire",
            chance = 0.06,
            degat_min = 40,
            groupe = nil
          }
        }
      },
      bassin = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_bassin_stable",
            chance = 0.2,
            degat_min = 25,
            groupe = "os"
          },
          {
            blessure = "fracture_bassin_instable",
            chance = 0.12,
            degat_min = 45,
            groupe = "os"
          }
        }
      },
      bras = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_fermee",
            chance = 0.3,
            degat_min = 10,
            groupe = "os"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.08,
            degat_min = 30,
            groupe = "os"
          },
          {
            blessure = "plaie_superficielle",
            chance = 0.4,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      jambe = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_fermee",
            chance = 0.35,
            degat_min = 10,
            groupe = "os"
          },
          {
            blessure = "fracture_femur",
            chance = 0.15,
            degat_min = 30,
            groupe = "os"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.12,
            degat_min = 30,
            groupe = "os"
          },
          {
            blessure = "hemorragie_arterielle",
            chance = 0.03,
            degat_min = 40,
            groupe = nil
          }
        }
      }
    },
    CHUTE = {
      jambe = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "entorse",
            chance = 0.5,
            degat_min = 0,
            groupe = "os"
          },
          {
            blessure = "fracture_fermee",
            chance = 0.35,
            degat_min = 15,
            groupe = "os"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.1,
            degat_min = 35,
            groupe = "os"
          },
          {
            blessure = "fracture_femur",
            chance = 0.1,
            degat_min = 40,
            groupe = "os"
          }
        }
      },
      bassin = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_bassin_stable",
            chance = 0.25,
            degat_min = 40,
            groupe = "os"
          },
          {
            blessure = "fracture_bassin_instable",
            chance = 0.12,
            degat_min = 60,
            groupe = "os"
          }
        }
      },
      abdomen = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "rachis_dorsolombaire",
            chance = 0.15,
            degat_min = 45,
            groupe = nil
          },
          {
            blessure = "lesion_rate",
            chance = 0.08,
            degat_min = 50,
            groupe = "organe"
          },
          {
            blessure = "lesion_rein",
            chance = 0.06,
            degat_min = 50,
            groupe = "organe"
          }
        }
      },
      thorax = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_cotes",
            chance = 0.3,
            degat_min = 50,
            groupe = nil
          },
          {
            blessure = "pneumothorax_simple",
            chance = 0.1,
            degat_min = 50,
            groupe = nil
          },
          {
            blessure = "contusion_pulmonaire",
            chance = 0.15,
            degat_min = 50,
            groupe = nil
          }
        }
      },
      tete = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "tc_leger",
            chance = 0.4,
            degat_min = 50,
            groupe = "crane"
          },
          {
            blessure = "fracture_crane",
            chance = 0.15,
            degat_min = 70,
            groupe = "crane"
          },
          {
            blessure = "tc_grave",
            chance = 0.1,
            degat_min = 80,
            groupe = "crane"
          }
        }
      },
      cou = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "rachis_cervical",
            chance = 0.08,
            degat_min = 60,
            groupe = nil
          }
        }
      },
      bras = {
        fallback = "contusion",
        entrees = {
          {
            blessure = "fracture_fermee",
            chance = 0.25,
            degat_min = 30,
            groupe = "os"
          },
          {
            blessure = "luxation",
            chance = 0.1,
            degat_min = 20,
            groupe = "os"
          }
        }
      }
    },
    EXPLOSION = {
      tete = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "tc_leger",
            chance = 0.4,
            degat_min = 20,
            groupe = "crane"
          },
          {
            blessure = "tc_grave",
            chance = 0.08,
            degat_min = 60,
            groupe = "crane"
          },
          {
            blessure = "trauma_oculaire",
            chance = 0.15,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "brulure_2s",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      cou = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "plaie_vasculaire_cou",
            chance = 0.05,
            degat_min = 30,
            groupe = nil
          }
        }
      },
      thorax = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "pneumothorax_simple",
            chance = 0.15,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "hemothorax",
            chance = 0.08,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "fracture_cotes",
            chance = 0.2,
            degat_min = 20,
            groupe = nil
          },
          {
            blessure = "brulure_2s",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      abdomen = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "perforation_digestive",
            chance = 0.1,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "lesion_foie",
            chance = 0.06,
            degat_min = 40,
            groupe = "organe"
          },
          {
            blessure = "evisceration",
            chance = 0.04,
            degat_min = 60,
            groupe = nil
          }
        }
      },
      bassin = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "fracture_bassin_instable",
            chance = 0.05,
            degat_min = 60,
            groupe = nil
          },
          {
            blessure = "lesion_vasculaire_jonctionnelle",
            chance = 0.05,
            degat_min = 50,
            groupe = nil
          }
        }
      },
      bras = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "amputation",
            chance = 0.05,
            degat_min = 80,
            groupe = "membre"
          },
          {
            blessure = "delabrement_membre",
            chance = 0.1,
            degat_min = 60,
            groupe = "membre"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.15,
            degat_min = 30,
            groupe = "membre"
          },
          {
            blessure = "hemorragie_arterielle",
            chance = 0.1,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "brulure_2s",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      jambe = {
        fallback = "plaie_eclat",
        entrees = {
          {
            blessure = "amputation",
            chance = 0.05,
            degat_min = 80,
            groupe = "membre"
          },
          {
            blessure = "delabrement_membre",
            chance = 0.1,
            degat_min = 60,
            groupe = "membre"
          },
          {
            blessure = "fracture_ouverte",
            chance = 0.15,
            degat_min = 30,
            groupe = "membre"
          },
          {
            blessure = "hemorragie_arterielle",
            chance = 0.1,
            degat_min = 30,
            groupe = nil
          },
          {
            blessure = "brulure_2s",
            chance = 0.2,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "rupture_tympan",
            chance = 0.6,
            degat_min = 10,
            groupe = nil
          },
          {
            blessure = "poumon_blast",
            chance = 0.2,
            degat_min = 40,
            groupe = nil
          }
        }
      }
    },
    BRULURE = {
      tete = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      cou = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      thorax = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      abdomen = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      bassin = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      bras = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      jambe = {
        fallback = "brulure_1",
        entrees = {
          {
            blessure = "brulure_2s",
            chance = 0.35,
            degat_min = 5,
            groupe = "degre"
          },
          {
            blessure = "brulure_2p",
            chance = 0.12,
            degat_min = 15,
            groupe = "degre"
          },
          {
            blessure = "brulure_3",
            chance = 0.05,
            degat_min = 30,
            groupe = "degre"
          }
        }
      },
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "inhalation_fumees",
            chance = 0.25,
            degat_min = 10,
            groupe = nil
          },
          {
            blessure = "brulure_va",
            chance = 0.1,
            degat_min = 20,
            groupe = nil
          }
        }
      }
    },
    CHIMIQUE = {
      cou = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      thorax = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      abdomen = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      bassin = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      bras = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      jambe = {
        fallback = "brulure_chimique",
        entrees = {}
      },
      tete = {
        fallback = "brulure_chimique",
        entrees = {
          {
            blessure = "brulure_oculaire_chimique",
            chance = 0.3,
            degat_min = 0,
            groupe = nil
          }
        }
      },
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "brulure_va",
            chance = 0.05,
            degat_min = 20,
            groupe = nil
          }
        }
      }
    },
    ELECTRIQUE = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "electrisation",
            chance = 1.0,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "brulure_electrique",
            chance = 0.6,
            degat_min = 10,
            groupe = nil
          }
        }
      }
    },
    TOXIQUE = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "envenimation",
            chance = 1.0,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    NEUROTOXIQUE = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "syndrome_cholinergique",
            chance = 1.0,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    RADIATION = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "irradiation",
            chance = 1.0,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    NOYADE = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "noyade",
            chance = 1.0,
            degat_min = 0,
            groupe = nil
          }
        }
      }
    },
    SONIQUE = {
      global = {
        fallback = nil,
        entrees = {
          {
            blessure = "rupture_tympan",
            chance = 0.5,
            degat_min = 0,
            groupe = nil
          },
          {
            blessure = "tc_leger",
            chance = 0.3,
            degat_min = 15,
            groupe = nil
          },
          {
            blessure = "poumon_blast",
            chance = 0.05,
            degat_min = 40,
            groupe = nil
          }
        }
      }
    }
  },
  imagerie = {
    examens = {
      echo = {
        nom = "Échographie / eFAST",
        lieux = { "terrain", "hopital" },
        niveau_min = "infirmier",
        mult_niveau = {
          medecin = 1.0,
          infirmier = 0.7
        },
        acquisition = 20,
        lecture = 0,
        efast = 60,
        patient_instable_ok = true,
        metal_ok = true,
        distance_max = 120,
        zones = {
          tete = { "onsd" },
          cou = { "cou" },
          thorax = { "pericarde", "pleural" },
          abdomen = { "morison", "splenorenal", "pelvien" },
          bassin = { "pelvien" },
          bras = { "membre" },
          jambe = { "membre" }
        },
        note = "Seul examen de terrain. Faisable pendant la réanimation. Dépend de l'opérateur."
      },
      radio = {
        nom = "Radiographie",
        lieux = { "hopital" },
        niveau_min = "infirmier",
        mult_niveau = {},
        acquisition = 45,
        lecture = 15,
        patient_instable_ok = true,
        metal_ok = true,
        distance_max = 120,
        zones = {
          tete = { "face" },
          cou = { "profil" },
          thorax = { "face" },
          abdomen = { "face" },
          bassin = { "face" },
          bras = { "face" },
          jambe = { "face" }
        },
        note = "Salle de radio ou appareil mobile au déchocage. Patient couché : pneumothorax souvent manqué."
      },
      scanner = {
        nom = "Scanner (TDM injectée)",
        lieux = { "hopital" },
        niveau_min = "medecin",
        mult_niveau = {},
        acquisition = 90,
        lecture = 60,
        patient_instable_ok = false,
        metal_ok = true,
        distance_max = 120,
        zones = {
          tete = { "axial_haut", "axial_base" },
          cou = { "sagittal" },
          thorax = { "axial_haut", "axial_bas" },
          abdomen = { "axial_haut", "axial_bas" },
          bassin = { "axial" },
          bras = { "coronal" },
          jambe = { "coronal" }
        },
        fenetres = { "parenchyme", "os", "poumon" },
        bodyscan = { "tete", "cou", "thorax", "abdomen", "bassin" },
        note = "Examen de référence du polytraumatisé stabilisé (TAS >= 90)."
      },
      irm = {
        nom = "IRM",
        lieux = { "hopital" },
        niveau_min = "medecin",
        mult_niveau = {},
        acquisition = 300,
        lecture = 60,
        patient_instable_ok = false,
        metal_ok = false,
        distance_max = 120,
        zones = {
          tete = { "axial" },
          cou = { "sagittal" },
          thorax = { "sagittal" },
          abdomen = { "sagittal" },
          bras = { "coronal" },
          jambe = { "coronal" }
        },
        note = "Thorax et abdomen : seul le rachis et la moelle sont lus. Refusée si métal (projectile, éclats)."
      }
    },
    regles = {
      tas_min_instable = 90,
      ml_alpha_min = 0.25,
      jitter_px = 10,
      sensibilite_memorisee = true
    },
    ancres = {
      ["radio/tete/face"] = {
        voute = { 0.3, 0.08, 0.4, 0.3 },
        face = { 0.3, 0.45, 0.4, 0.35 },
        cerveau = { 0.3, 0.12, 0.4, 0.35 }
      },
      ["radio/cou/profil"] = {
        rachis = { 0.42, 0.15, 0.18, 0.7 },
        parties_molles = { 0.55, 0.15, 0.25, 0.7 },
        larynx = { 0.62, 0.35, 0.15, 0.2 }
      },
      ["radio/thorax/face"] = {
        hemithorax = { 0.12, 0.1, 0.36, 0.7 },
        apex = { 0.15, 0.08, 0.3, 0.18 },
        base = { 0.12, 0.62, 0.36, 0.2 },
        cotes = { 0.08, 0.25, 0.18, 0.45 },
        mediastin = { 0.4, 0.08, 0.2, 0.45 },
        coeur = { 0.38, 0.45, 0.32, 0.3 },
        parties_molles = { 0.02, 0.15, 0.16, 0.6 },
        poumons = { 0.1, 0.1, 0.8, 0.7 },
        trachee = { 0.46, 0.0, 0.08, 0.3 }
      },
      ["radio/abdomen/face"] = {
        coupoles = { 0.1, 0.02, 0.8, 0.15 },
        abdomen = { 0.1, 0.1, 0.8, 0.75 },
        rachis = { 0.44, 0.05, 0.12, 0.85 }
      },
      ["radio/bassin/face"] = {
        cadre = { 0.12, 0.25, 0.76, 0.55 },
        branches = { 0.3, 0.55, 0.18, 0.22 },
        symphyse = { 0.44, 0.58, 0.12, 0.18 },
        sacro_iliaque = { 0.3, 0.25, 0.14, 0.25 },
        parties_molles = { 0.1, 0.2, 0.8, 0.7 }
      },
      ["radio/bras/face"] = {
        diaphyse = { 0.4, 0.25, 0.2, 0.4 },
        articulation = { 0.38, 0.05, 0.24, 0.18 },
        parties_molles = { 0.3, 0.15, 0.4, 0.7 },
        moignon = { 0.35, 0.55, 0.3, 0.25 }
      },
      ["radio/jambe/face"] = {
        diaphyse = { 0.4, 0.3, 0.2, 0.4 },
        femur = { 0.38, 0.05, 0.24, 0.45 },
        articulation = { 0.36, 0.45, 0.28, 0.15 },
        parties_molles = { 0.28, 0.1, 0.44, 0.8 },
        moignon = { 0.35, 0.55, 0.3, 0.25 }
      },
      ["scanner/tete/axial_haut"] = {
        voute_hemi = { 0.12, 0.08, 0.38, 0.84 },
        parenchyme_hemi = { 0.18, 0.14, 0.32, 0.72 },
        ligne_mediane = { 0.45, 0.1, 0.1, 0.8 },
        cerveau = { 0.15, 0.12, 0.7, 0.76 },
        scalp = { 0.05, 0.02, 0.45, 0.4 }
      },
      ["scanner/tete/axial_base"] = {
        face = { 0.25, 0.05, 0.5, 0.4 },
        orbite = { 0.28, 0.12, 0.18, 0.16 },
        rocher = { 0.18, 0.48, 0.2, 0.15 },
        citernes = { 0.4, 0.45, 0.2, 0.2 },
        cerveau = { 0.15, 0.3, 0.7, 0.6 }
      },
      ["scanner/cou/sagittal"] = {
        rachis = { 0.45, 0.1, 0.18, 0.8 },
        moelle = { 0.52, 0.1, 0.06, 0.8 },
        larynx = { 0.25, 0.3, 0.18, 0.25 },
        vaisseaux = { 0.3, 0.2, 0.2, 0.6 },
        parties_molles = { 0.15, 0.1, 0.3, 0.8 }
      },
      ["scanner/thorax/axial_haut"] = {
        poumon = { 0.08, 0.15, 0.4, 0.7 },
        plevre_ant = { 0.12, 0.15, 0.34, 0.25 },
        aorte = { 0.48, 0.38, 0.14, 0.14 },
        mediastin = { 0.4, 0.3, 0.22, 0.35 },
        cotes = { 0.04, 0.1, 0.18, 0.8 },
        parties_molles = { 0.02, 0.08, 0.2, 0.84 },
        rachis = { 0.44, 0.7, 0.12, 0.14 }
      },
      ["scanner/thorax/axial_bas"] = {
        poumon = { 0.08, 0.15, 0.4, 0.7 },
        plevre_post = { 0.1, 0.6, 0.38, 0.25 },
        coeur = { 0.34, 0.2, 0.36, 0.4 },
        pericarde = { 0.32, 0.18, 0.4, 0.44 },
        cotes = { 0.04, 0.1, 0.18, 0.8 },
        parties_molles = { 0.02, 0.08, 0.2, 0.84 },
        rachis = { 0.44, 0.7, 0.12, 0.14 },
        poumons = { 0.06, 0.15, 0.88, 0.7 }
      },
      ["scanner/abdomen/axial_haut"] = {
        foie = { 0.08, 0.15, 0.42, 0.55 },
        rate = { 0.62, 0.25, 0.26, 0.35 },
        hemoperitoine = { 0.06, 0.1, 0.88, 0.75 },
        air_libre = { 0.3, 0.06, 0.4, 0.12 },
        parties_molles = { 0.02, 0.05, 0.96, 0.9 },
        rachis = { 0.44, 0.68, 0.12, 0.16 },
        aorte = { 0.46, 0.58, 0.1, 0.1 }
      },
      ["scanner/abdomen/axial_bas"] = {
        rein = { 0.18, 0.45, 0.2, 0.28 },
        retroperitoine = { 0.3, 0.45, 0.4, 0.3 },
        hemoperitoine = { 0.06, 0.2, 0.88, 0.65 },
        anses = { 0.25, 0.15, 0.5, 0.4 },
        trajet = { 0.2, 0.1, 0.4, 0.5 },
        parties_molles = { 0.02, 0.05, 0.96, 0.9 },
        rachis = { 0.44, 0.68, 0.12, 0.16 }
      },
      ["scanner/bassin/axial"] = {
        cadre = { 0.1, 0.2, 0.8, 0.6 },
        hematome_pelvien = { 0.25, 0.3, 0.5, 0.4 },
        vessie = { 0.38, 0.25, 0.24, 0.22 },
        vaisseaux_iliaques = { 0.22, 0.3, 0.18, 0.2 },
        parties_molles = { 0.02, 0.05, 0.96, 0.9 },
        rachis = { 0.42, 0.65, 0.16, 0.18 }
      },
      ["scanner/bras/coronal"] = {
        diaphyse = { 0.4, 0.25, 0.2, 0.4 },
        articulation = { 0.38, 0.05, 0.24, 0.18 },
        parties_molles = { 0.28, 0.1, 0.44, 0.8 },
        moignon = { 0.35, 0.55, 0.3, 0.25 }
      },
      ["scanner/jambe/coronal"] = {
        diaphyse = { 0.4, 0.3, 0.2, 0.4 },
        femur = { 0.38, 0.05, 0.24, 0.45 },
        articulation = { 0.36, 0.45, 0.28, 0.15 },
        parties_molles = { 0.28, 0.1, 0.44, 0.8 },
        moignon = { 0.35, 0.55, 0.3, 0.25 }
      },
      ["irm/tete/axial"] = {
        cerveau = { 0.15, 0.12, 0.7, 0.76 },
        voute_hemi = { 0.12, 0.08, 0.38, 0.84 }
      },
      ["irm/cou/sagittal"] = {
        moelle = { 0.5, 0.1, 0.08, 0.8 },
        ligaments = { 0.42, 0.1, 0.24, 0.8 },
        rachis = { 0.42, 0.1, 0.24, 0.8 }
      },
      ["irm/thorax/sagittal"] = {
        moelle = { 0.5, 0.05, 0.08, 0.9 },
        rachis = { 0.42, 0.05, 0.24, 0.9 }
      },
      ["irm/abdomen/sagittal"] = {
        moelle = { 0.5, 0.05, 0.08, 0.7 },
        rachis = { 0.42, 0.05, 0.24, 0.9 }
      },
      ["irm/bras/coronal"] = {
        diaphyse = { 0.4, 0.25, 0.2, 0.4 },
        articulation = { 0.36, 0.05, 0.28, 0.2 },
        muscles = { 0.28, 0.15, 0.44, 0.7 },
        nerf = { 0.46, 0.1, 0.08, 0.8 }
      },
      ["irm/jambe/coronal"] = {
        diaphyse = { 0.4, 0.3, 0.2, 0.4 },
        articulation = { 0.34, 0.42, 0.32, 0.2 },
        muscles = { 0.28, 0.15, 0.44, 0.7 },
        nerf = { 0.46, 0.1, 0.08, 0.8 }
      },
      ["echo/tete/onsd"] = {
        gaine = { 0.42, 0.35, 0.16, 0.45 },
        globe = { 0.25, 0.05, 0.5, 0.35 }
      },
      ["echo/cou/cou"] = {
        vaisseaux = { 0.25, 0.35, 0.5, 0.3 },
        parties_molles = { 0.1, 0.1, 0.8, 0.35 }
      },
      ["echo/thorax/pericarde"] = {
        pericarde = { 0.18, 0.25, 0.64, 0.55 },
        cavites_droites = { 0.25, 0.3, 0.25, 0.25 },
        coeur = { 0.25, 0.3, 0.5, 0.45 }
      },
      ["echo/thorax/pleural"] = {
        ligne_pleurale = { 0.1, 0.35, 0.8, 0.08 },
        sous_pleural = { 0.1, 0.43, 0.8, 0.45 },
        cul_de_sac = { 0.15, 0.45, 0.7, 0.4 },
        cote = { 0.1, 0.2, 0.25, 0.15 }
      },
      ["echo/abdomen/morison"] = {
        espace = { 0.3, 0.4, 0.4, 0.1 },
        foie = { 0.1, 0.1, 0.55, 0.4 },
        rein = { 0.35, 0.5, 0.4, 0.3 },
        retro = { 0.4, 0.7, 0.4, 0.2 }
      },
      ["echo/abdomen/splenorenal"] = {
        espace = { 0.3, 0.38, 0.4, 0.1 },
        rate = { 0.1, 0.1, 0.5, 0.35 },
        rein = { 0.35, 0.5, 0.4, 0.3 }
      },
      ["echo/abdomen/pelvien"] = {
        douglas = { 0.3, 0.55, 0.4, 0.25 },
        vessie = { 0.25, 0.15, 0.5, 0.4 }
      },
      ["echo/bassin/pelvien"] = {
        douglas = { 0.3, 0.55, 0.4, 0.25 },
        vessie = { 0.25, 0.15, 0.5, 0.4 }
      },
      ["echo/bras/membre"] = {
        parties_molles = { 0.1, 0.15, 0.8, 0.4 },
        corticale = { 0.1, 0.6, 0.8, 0.1 },
        ligament = { 0.3, 0.3, 0.4, 0.2 },
        nerf = { 0.35, 0.35, 0.3, 0.12 }
      },
      ["echo/jambe/membre"] = {
        parties_molles = { 0.1, 0.15, 0.8, 0.4 },
        corticale = { 0.1, 0.6, 0.8, 0.1 },
        ligament = { 0.3, 0.3, 0.4, 0.2 },
        nerf = { 0.35, 0.35, 0.3, 0.12 }
      }
    },
    calques = {
      ct_tete_hematome_sc = {
        base = "scanner/tete/axial_haut",
        ancre = "scalp",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_trajet = {
        base = "scanner/tete/axial_haut",
        ancre = "scalp",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_eclats = {
        base = "scanner/tete/axial_haut",
        ancre = "scalp",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_tete_projectile = {
        base = "scanner/tete/axial_haut",
        ancre = "scalp",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_cou_hematome_sc = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_cou_trajet = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_cou_eclats = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_cou_projectile = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_thorax_hematome_sc = {
        base = "scanner/thorax/axial_haut",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_trajet = {
        base = "scanner/thorax/axial_haut",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_eclats = {
        base = "scanner/thorax/axial_haut",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_thorax_projectile = {
        base = "scanner/thorax/axial_haut",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_abdomen_hematome_sc = {
        base = "scanner/abdomen/axial_bas",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_trajet = {
        base = "scanner/abdomen/axial_bas",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_eclats = {
        base = "scanner/abdomen/axial_bas",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_abdomen_projectile = {
        base = "scanner/abdomen/axial_bas",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_bassin_hematome_sc = {
        base = "scanner/bassin/axial",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bassin_trajet = {
        base = "scanner/bassin/axial",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bassin_eclats = {
        base = "scanner/bassin/axial",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_bassin_projectile = {
        base = "scanner/bassin/axial",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_bras_hematome_sc = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bras_trajet = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bras_eclats = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_bras_projectile = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_jambe_hematome_sc = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_jambe_trajet = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_jambe_eclats = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_jambe_projectile = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_cou_eclats = {
        base = "radio/cou/profil",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_cou_projectile = {
        base = "radio/cou/profil",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_cou_emphyseme = {
        base = "radio/cou/profil",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_thorax_eclats = {
        base = "radio/thorax/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_thorax_projectile = {
        base = "radio/thorax/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_thorax_emphyseme = {
        base = "radio/thorax/face",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_abdomen_eclats = {
        base = "radio/abdomen/face",
        ancre = "abdomen",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_abdomen_projectile = {
        base = "radio/abdomen/face",
        ancre = "abdomen",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_abdomen_emphyseme = {
        base = "radio/abdomen/face",
        ancre = "abdomen",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_bassin_eclats = {
        base = "radio/bassin/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_bassin_projectile = {
        base = "radio/bassin/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_bassin_emphyseme = {
        base = "radio/bassin/face",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_bras_eclats = {
        base = "radio/bras/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_bras_projectile = {
        base = "radio/bras/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_bras_emphyseme = {
        base = "radio/bras/face",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_jambe_eclats = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_jambe_projectile = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_jambe_emphyseme = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_tete_eclats = {
        base = "radio/tete/face",
        ancre = "face",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_tete_projectile = {
        base = "radio/tete/face",
        ancre = "cerveau",
        lat = true,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_bras_fracture = {
        base = "radio/bras/face",
        ancre = "diaphyse",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bras_fracture_comminutive = {
        base = "radio/bras/face",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bras_luxation = {
        base = "radio/bras/face",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bras_amputation = {
        base = "radio/bras/face",
        ancre = "moignon",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_bras_fracture = {
        base = "scanner/bras/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_bras_fracture_comminutive = {
        base = "scanner/bras/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_bras_luxation = {
        base = "scanner/bras/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_bras_amputation = {
        base = "scanner/bras/coronal",
        ancre = "moignon",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_bras_extravasation = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_bras_hematome_profond = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bras_oedeme_musculaire = {
        base = "scanner/bras/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      irm_bras_fracture = {
        base = "irm/bras/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_bras_luxation = {
        base = "irm/bras/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_bras_ligament = {
        base = "irm/bras/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_bras_nerf = {
        base = "irm/bras/coronal",
        ancre = "nerf",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_bras_oedeme_musculaire = {
        base = "irm/bras/coronal",
        ancre = "muscles",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_hematome = {
        base = "echo/bras/membre",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_hematome_pulsatile = {
        base = "echo/bras/membre",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "doppler_turbulent"
      },
      us_bras_corticale = {
        base = "echo/bras/membre",
        ancre = "corticale",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_ligament = {
        base = "echo/bras/membre",
        ancre = "ligament",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_nerf = {
        base = "echo/bras/membre",
        ancre = "nerf",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_corps_etranger = {
        base = "echo/bras/membre",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_bras_oedeme = {
        base = "echo/bras/membre",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_fracture = {
        base = "radio/jambe/face",
        ancre = "diaphyse",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_fracture_comminutive = {
        base = "radio/jambe/face",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_luxation = {
        base = "radio/jambe/face",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_amputation = {
        base = "radio/jambe/face",
        ancre = "moignon",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_jambe_fracture = {
        base = "scanner/jambe/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_jambe_fracture_comminutive = {
        base = "scanner/jambe/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_jambe_luxation = {
        base = "scanner/jambe/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_jambe_amputation = {
        base = "scanner/jambe/coronal",
        ancre = "moignon",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_jambe_extravasation = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 3,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_jambe_hematome_profond = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_jambe_oedeme_musculaire = {
        base = "scanner/jambe/coronal",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      irm_jambe_fracture = {
        base = "irm/jambe/coronal",
        ancre = "diaphyse",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_jambe_luxation = {
        base = "irm/jambe/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_jambe_ligament = {
        base = "irm/jambe/coronal",
        ancre = "articulation",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_jambe_nerf = {
        base = "irm/jambe/coronal",
        ancre = "nerf",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_jambe_oedeme_musculaire = {
        base = "irm/jambe/coronal",
        ancre = "muscles",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_hematome = {
        base = "echo/jambe/membre",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_hematome_pulsatile = {
        base = "echo/jambe/membre",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "doppler_turbulent"
      },
      us_jambe_corticale = {
        base = "echo/jambe/membre",
        ancre = "corticale",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_ligament = {
        base = "echo/jambe/membre",
        ancre = "ligament",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_nerf = {
        base = "echo/jambe/membre",
        ancre = "nerf",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_corps_etranger = {
        base = "echo/jambe/membre",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_jambe_oedeme = {
        base = "echo/jambe/membre",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_fracture_femur = {
        base = "radio/jambe/face",
        ancre = "femur",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_jambe_fracture_femur = {
        base = "scanner/jambe/coronal",
        ancre = "femur",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_jambe_hematome_cuisse = {
        base = "scanner/jambe/coronal",
        ancre = "femur",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_contusions = {
        base = "scanner/tete/axial_haut",
        ancre = "parenchyme_hemi",
        lat = true,
        var = 3,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_oedeme = {
        base = "scanner/tete/axial_haut",
        ancre = "cerveau",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_fracture = {
        base = "scanner/tete/axial_haut",
        ancre = "voute_hemi",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_tete_embarrure = {
        base = "scanner/tete/axial_haut",
        ancre = "voute_hemi",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_tete_pneumencephalie = {
        base = "scanner/tete/axial_haut",
        ancre = "parenchyme_hemi",
        lat = true,
        var = 1,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      ct_tete_trajet_projectile = {
        base = "scanner/tete/axial_haut",
        ancre = "cerveau",
        lat = false,
        var = 3,
        mode = "add",
        fen = nil,
        anim = nil
      },
      ct_tete_hed = {
        base = "scanner/tete/axial_haut",
        ancre = "voute_hemi",
        lat = true,
        var = 2,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_hsd = {
        base = "scanner/tete/axial_haut",
        ancre = "voute_hemi",
        lat = true,
        var = 2,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_deviation = {
        base = "scanner/tete/axial_haut",
        ancre = "ligne_mediane",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_citernes = {
        base = "scanner/tete/axial_base",
        ancre = "citernes",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_tete_fracture_face = {
        base = "scanner/tete/axial_base",
        ancre = "face",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_tete_parties_molles_face = {
        base = "scanner/tete/axial_base",
        ancre = "face",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_tete_globe = {
        base = "scanner/tete/axial_base",
        ancre = "orbite",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_tete_rocher = {
        base = "scanner/tete/axial_base",
        ancre = "rocher",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_tete_air_vasculaire = {
        base = "scanner/tete/axial_haut",
        ancre = "cerveau",
        lat = false,
        var = 1,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_tete_fracture = {
        base = "radio/tete/face",
        ancre = "voute",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_tete_fracture_face = {
        base = "radio/tete/face",
        ancre = "face",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_tete_lesions_axonales = {
        base = "irm/tete/axial",
        ancre = "cerveau",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_tete_contusions = {
        base = "irm/tete/axial",
        ancre = "cerveau",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_tete_hematome = {
        base = "irm/tete/axial",
        ancre = "voute_hemi",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_tete_ciel_etoile = {
        base = "irm/tete/axial",
        ancre = "cerveau",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_tete_onsd = {
        base = "echo/tete/onsd",
        ancre = "gaine",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_tete_globe = {
        base = "echo/tete/onsd",
        ancre = "globe",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_cou_extravasation = {
        base = "scanner/cou/sagittal",
        ancre = "vaisseaux",
        lat = false,
        var = 1,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_cou_hematome = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_cou_plaie_trachee = {
        base = "scanner/cou/sagittal",
        ancre = "larynx",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "poumon",
        anim = nil
      },
      ct_cou_fracture_larynx = {
        base = "scanner/cou/sagittal",
        ancre = "larynx",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_cou_oedeme_va = {
        base = "scanner/cou/sagittal",
        ancre = "larynx",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_cou_fracture_rachis = {
        base = "scanner/cou/sagittal",
        ancre = "rachis",
        lat = false,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_cou_emphyseme = {
        base = "scanner/cou/sagittal",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "mul",
        fen = "poumon",
        anim = nil
      },
      rx_cou_fracture_rachis = {
        base = "radio/cou/profil",
        ancre = "rachis",
        lat = false,
        var = 3,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_cou_moelle = {
        base = "irm/cou/sagittal",
        ancre = "moelle",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_cou_moelle_etendue = {
        base = "irm/cou/sagittal",
        ancre = "moelle",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_cou_ligaments = {
        base = "irm/cou/sagittal",
        ancre = "ligaments",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_cou_hematome = {
        base = "echo/cou/cou",
        ancre = "vaisseaux",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "doppler_turbulent"
      },
      rx_thorax_fracture_cotes = {
        base = "radio/thorax/face",
        ancre = "cotes",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_volet = {
        base = "radio/thorax/face",
        ancre = "cotes",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_contusion = {
        base = "radio/thorax/face",
        ancre = "hemithorax",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_pneumothorax = {
        base = "radio/thorax/face",
        ancre = "apex",
        lat = true,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_thorax_pneumothorax_compressif = {
        base = "radio/thorax/face",
        ancre = "hemithorax",
        lat = true,
        var = 1,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_thorax_deviation_mediastin = {
        base = "radio/thorax/face",
        ancre = "mediastin",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_hemothorax = {
        base = "radio/thorax/face",
        ancre = "base",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_hemothorax_massif = {
        base = "radio/thorax/face",
        ancre = "hemithorax",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_mediastin_large = {
        base = "radio/thorax/face",
        ancre = "mediastin",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_silhouette = {
        base = "radio/thorax/face",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_opacites_bilaterales = {
        base = "radio/thorax/face",
        ancre = "poumons",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_encombrement = {
        base = "radio/thorax/face",
        ancre = "poumons",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_thorax_fracture_cotes = {
        base = "scanner/thorax/axial_bas",
        ancre = "cotes",
        lat = true,
        var = 3,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_thorax_contusion = {
        base = "scanner/thorax/axial_bas",
        ancre = "poumon",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "poumon",
        anim = nil
      },
      ct_thorax_pneumothorax = {
        base = "scanner/thorax/axial_haut",
        ancre = "plevre_ant",
        lat = true,
        var = 2,
        mode = "mul",
        fen = "poumon",
        anim = nil
      },
      ct_thorax_pneumothorax_compressif = {
        base = "scanner/thorax/axial_haut",
        ancre = "poumon",
        lat = true,
        var = 1,
        mode = "mul",
        fen = "poumon",
        anim = nil
      },
      ct_thorax_hemothorax = {
        base = "scanner/thorax/axial_bas",
        ancre = "plevre_post",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_hemopericarde = {
        base = "scanner/thorax/axial_bas",
        ancre = "pericarde",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_rupture_aorte = {
        base = "scanner/thorax/axial_haut",
        ancre = "aorte",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_hematome_mediastin = {
        base = "scanner/thorax/axial_haut",
        ancre = "mediastin",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_thorax_verre_depoli = {
        base = "scanner/thorax/axial_bas",
        ancre = "poumons",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "poumon",
        anim = nil
      },
      ct_thorax_air_vasculaire = {
        base = "scanner/thorax/axial_bas",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      ct_thorax_fracture_vertebre = {
        base = "scanner/thorax/axial_haut",
        ancre = "rachis",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      rx_thorax_fracture_vertebre = {
        base = "radio/thorax/face",
        ancre = "mediastin",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_thorax_pneumothorax = {
        base = "echo/thorax/pleural",
        ancre = "ligne_pleurale",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "glissement_absent"
      },
      us_thorax_hemothorax = {
        base = "echo/thorax/pleural",
        ancre = "cul_de_sac",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_thorax_lignes_b = {
        base = "echo/thorax/pleural",
        ancre = "sous_pleural",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_thorax_fracture_cote = {
        base = "echo/thorax/pleural",
        ancre = "cote",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_thorax_epanchement_pericarde = {
        base = "echo/thorax/pericarde",
        ancre = "pericarde",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_thorax_tamponnade = {
        base = "echo/thorax/pericarde",
        ancre = "pericarde",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "collapsus_vd"
      },
      us_thorax_hypokinesie = {
        base = "echo/thorax/pericarde",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "hypokinesie"
      },
      us_thorax_bulles = {
        base = "echo/thorax/pericarde",
        ancre = "cavites_droites",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "bulles"
      },
      us_thorax_fibrillation = {
        base = "echo/thorax/pericarde",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "fibrillation"
      },
      us_thorax_aesp = {
        base = "echo/thorax/pericarde",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "contraction_faible"
      },
      us_thorax_immobile = {
        base = "echo/thorax/pericarde",
        ancre = "coeur",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = "immobile"
      },
      ct_abdomen_laceration_foie = {
        base = "scanner/abdomen/axial_haut",
        ancre = "foie",
        lat = false,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_laceration_rate = {
        base = "scanner/abdomen/axial_haut",
        ancre = "rate",
        lat = false,
        var = 3,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_blush_foie = {
        base = "scanner/abdomen/axial_haut",
        ancre = "foie",
        lat = false,
        var = 1,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_blush_rate = {
        base = "scanner/abdomen/axial_haut",
        ancre = "rate",
        lat = false,
        var = 1,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_hemoperitoine = {
        base = "scanner/abdomen/axial_haut",
        ancre = "hemoperitoine",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_pneumoperitoine = {
        base = "scanner/abdomen/axial_haut",
        ancre = "air_libre",
        lat = false,
        var = 1,
        mode = "mul",
        fen = "poumon",
        anim = nil
      },
      ct_abdomen_lesion_rein = {
        base = "scanner/abdomen/axial_bas",
        ancre = "rein",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_hematome_retroperitoneal = {
        base = "scanner/abdomen/axial_bas",
        ancre = "retroperitoine",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_extravasation_aorte = {
        base = "scanner/abdomen/axial_haut",
        ancre = "aorte",
        lat = false,
        var = 1,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_infiltration = {
        base = "scanner/abdomen/axial_bas",
        ancre = "anses",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_abdomen_evisceration = {
        base = "scanner/abdomen/axial_bas",
        ancre = "parties_molles",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_abdomen_fracture_vertebre = {
        base = "scanner/abdomen/axial_bas",
        ancre = "rachis",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      rx_abdomen_pneumoperitoine = {
        base = "radio/abdomen/face",
        ancre = "coupoles",
        lat = false,
        var = 2,
        mode = "mul",
        fen = nil,
        anim = nil
      },
      rx_abdomen_fracture_vertebre = {
        base = "radio/abdomen/face",
        ancre = "rachis",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_abdomen_morison = {
        base = "echo/abdomen/morison",
        ancre = "espace",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_abdomen_splenorenal = {
        base = "echo/abdomen/splenorenal",
        ancre = "espace",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_abdomen_douglas = {
        base = "echo/abdomen/pelvien",
        ancre = "douglas",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_abdomen_perirenal = {
        base = "echo/abdomen/morison",
        ancre = "rein",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      us_abdomen_retroperitoine = {
        base = "echo/abdomen/morison",
        ancre = "retro",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_thorax_moelle = {
        base = "irm/thorax/sagittal",
        ancre = "moelle",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_abdomen_moelle = {
        base = "irm/abdomen/sagittal",
        ancre = "moelle",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_thorax_moelle_etendue = {
        base = "irm/thorax/sagittal",
        ancre = "moelle",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      irm_abdomen_moelle_etendue = {
        base = "irm/abdomen/sagittal",
        ancre = "moelle",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bassin_fracture_branches = {
        base = "radio/bassin/face",
        ancre = "branches",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bassin_open_book = {
        base = "radio/bassin/face",
        ancre = "cadre",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bassin_open_book_reduit = {
        base = "radio/bassin/face",
        ancre = "cadre",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_bassin_fracture = {
        base = "scanner/bassin/axial",
        ancre = "cadre",
        lat = true,
        var = 2,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_bassin_disjonction = {
        base = "scanner/bassin/axial",
        ancre = "cadre",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = "os",
        anim = nil
      },
      ct_bassin_hematome = {
        base = "scanner/bassin/axial",
        ancre = "hematome_pelvien",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      ct_bassin_blush = {
        base = "scanner/bassin/axial",
        ancre = "vaisseaux_iliaques",
        lat = true,
        var = 1,
        mode = "add",
        fen = "parenchyme",
        anim = nil
      },
      ct_bassin_vessie = {
        base = "scanner/bassin/axial",
        ancre = "vessie",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = "parenchyme",
        anim = nil
      },
      us_bassin_douglas = {
        base = "echo/bassin/pelvien",
        ancre = "douglas",
        lat = false,
        var = 2,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_drain = {
        base = "radio/thorax/face",
        ancre = "hemithorax",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_cathlon = {
        base = "radio/thorax/face",
        ancre = "apex",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_thorax_sonde_iot = {
        base = "radio/thorax/face",
        ancre = "trachee",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      ct_thorax_drain = {
        base = "scanner/thorax/axial_bas",
        ancre = "plevre_post",
        lat = true,
        var = 1,
        mode = "add",
        fen = nil,
        anim = nil
      },
      rx_cou_collier = {
        base = "radio/cou/profil",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_cou_canule = {
        base = "radio/cou/profil",
        ancre = "larynx",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bassin_ceinture = {
        base = "radio/bassin/face",
        ancre = "parties_molles",
        lat = false,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bras_attelle = {
        base = "radio/bras/face",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_bras_garrot = {
        base = "radio/bras/face",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_attelle = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_garrot = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_attelle_traction = {
        base = "radio/jambe/face",
        ancre = "parties_molles",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      },
      rx_jambe_aiguille_io = {
        base = "radio/jambe/face",
        ancre = "articulation",
        lat = true,
        var = 1,
        mode = "alpha",
        fen = nil,
        anim = nil
      }
    },
    dispositifs = {
      drainage_thoracique = { "rx_thorax_drain", "ct_thorax_drain" },
      exsufflation_aiguille = { "rx_thorax_cathlon" },
      thoracostomie_doigt = {},
      iot = { "rx_thorax_sonde_iot" },
      collier_cervical = { "rx_cou_collier" },
      cricothyroidotomie = { "rx_cou_canule" },
      ceinture_pelvienne = { "rx_bassin_ceinture" },
      attelle = { "rx_{z}_attelle" },
      garrot = { "rx_{z}_garrot" },
      attelle_traction = { "rx_jambe_attelle_traction" },
      vio = { "rx_jambe_aiguille_io" }
    },
    substitutions = {
      ceinture_pelvienne = {
        rx_bassin_open_book = "rx_bassin_open_book_reduit"
      }
    },
    mecanisme = {
      BALLE = {
        radio = {
          {
            calque = "rx_{z}_projectile",
            cr = "Corps étranger métallique (projectile) en place",
            sens = 0.7,
            tag = "metal"
          }
        },
        scanner = {
          {
            calque = "ct_{z}_projectile",
            cr = "Projectile métallique en place, artefacts en étoile",
            sens = 0.7,
            tag = "metal"
          }
        }
      }
    },
    signes = {
      plaie_superficielle = {
        note = "Diagnostic clinique ; imagerie inutile.",
        scanner = {
          {
            calque = "ct_{z}_hematome_sc",
            cr = "Infiltration discrète des parties molles superficielles",
            sens = 0.6
          }
        }
      },
      contusion = {
        note = "Hématome des parties molles, sans lésion profonde.",
        scanner = {
          {
            calque = "ct_{z}_hematome_sc",
            cr = "Hématome des parties molles",
            sens = 0.9
          }
        },
        echo = {
          {
            calque = "us_{z}_hematome",
            cr = "Collection hypoéchogène sous-cutanée",
            sens = 0.8
          }
        },
        irm = {
          {
            calque = "irm_{z}_oedeme_musculaire",
            cr = "Œdème et hématome musculaire",
            sens = 1.0
          }
        }
      },
      plaie_profonde = {
        note = "Trajet visible au scanner ; la radio cherche surtout un corps étranger.",
        radio = {
          {
            calque = "rx_{z}_emphyseme",
            cr = "Bulles d'air dans les parties molles le long du trajet",
            sens = 0.6
          }
        },
        scanner = {
          {
            calque = "ct_{z}_trajet",
            cr = "Trajet lésionnel des parties molles avec air et hématome",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_{z}_hematome",
            cr = "Hématome le long du trajet",
            sens = 0.7
          }
        }
      },
      hemorragie_arterielle = {
        note = "Saignement extériorisé : l'imagerie ne doit pas retarder le garrot.",
        scanner = {
          {
            calque = "ct_{z}_extravasation",
            cr = "Fuite active de produit de contraste artériel (blush)",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_{z}_hematome_pulsatile",
            cr = "Hématome avec flux turbulent au Doppler",
            sens = 0.8
          }
        }
      },
      hemorragie_veineuse = {
        note = "",
        scanner = {
          {
            calque = "ct_{z}_hematome_profond",
            cr = "Volumineux hématome intramusculaire, pas de fuite artérielle",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_{z}_hematome",
            cr = "Hématome profond hypoéchogène",
            sens = 0.8
          }
        }
      },
      lesion_vasculaire_jonctionnelle = {
        note = "Scanner seulement si le saignement est contrôlé.",
        scanner = {
          {
            calque = "ct_bassin_blush",
            cr = "Fuite de contraste de l'axe iliaque ou fémoral commun",
            sens = 1.0
          },
          {
            calque = "ct_bassin_hematome",
            cr = "Hématome de la racine de cuisse",
            sens = 1.0,
            ref_ml = 800
          }
        },
        echo = {
          {
            calque = "us_bassin_douglas",
            cr = "Hématome de la racine de cuisse, sans épanchement intra-abdominal",
            sens = 0.4
          }
        }
      },
      fracture_fermee = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_fracture",
            cr = "Fracture diaphysaire déplacée",
            sens = 0.95
          }
        },
        scanner = {
          {
            calque = "ct_{z}_fracture",
            cr = "Fracture diaphysaire, fragments déplacés",
            sens = 1.0
          }
        },
        irm = {
          {
            calque = "irm_{z}_fracture",
            cr = "Trait de fracture et œdème osseux",
            sens = 0.9
          }
        },
        echo = {
          {
            calque = "us_{z}_corticale",
            cr = "Rupture de la corticale osseuse (échographie osseuse)",
            sens = 0.5
          }
        }
      },
      fracture_ouverte = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_fracture",
            cr = "Fracture déplacée",
            sens = 0.95
          },
          {
            calque = "rx_{z}_emphyseme",
            cr = "Air dans les parties molles en regard du foyer",
            sens = 0.8
          }
        },
        scanner = {
          {
            calque = "ct_{z}_fracture",
            cr = "Fracture ouverte : foyer communiquant avec la peau, bulles d'air",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_{z}_corticale",
            cr = "Rupture de la corticale osseuse",
            sens = 0.5
          }
        }
      },
      fracture_femur = {
        note = "Saignement interne de la cuisse visible au scanner.",
        radio = {
          {
            calque = "rx_jambe_fracture_femur",
            cr = "Fracture diaphysaire du fémur, chevauchement des fragments",
            sens = 1.0
          }
        },
        scanner = {
          {
            calque = "ct_jambe_fracture_femur",
            cr = "Fracture diaphysaire du fémur",
            sens = 1.0
          },
          {
            calque = "ct_jambe_hematome_cuisse",
            cr = "Hématome de cuisse",
            sens = 1.0,
            seuil_ml = 200,
            ref_ml = 1500
          }
        },
        irm = {
          {
            calque = "irm_jambe_fracture",
            cr = "Fracture du fémur",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_jambe_corticale",
            cr = "Rupture de la corticale fémorale",
            sens = 0.6
          }
        }
      },
      luxation = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_luxation",
            cr = "Perte de congruence articulaire (luxation)",
            sens = 1.0
          }
        },
        scanner = {
          {
            calque = "ct_{z}_luxation",
            cr = "Luxation, pas de fracture associée",
            sens = 1.0
          }
        },
        irm = {
          {
            calque = "irm_{z}_luxation",
            cr = "Luxation avec lésions capsulo-ligamentaires",
            sens = 1.0
          }
        }
      },
      entorse = {
        note = "Radio normale : elle sert à éliminer une fracture.",
        irm = {
          {
            calque = "irm_{z}_ligament",
            cr = "Rupture partielle ligamentaire et œdème",
            sens = 0.95
          }
        },
        echo = {
          {
            calque = "us_{z}_ligament",
            cr = "Ligament épaissi et hypoéchogène",
            sens = 0.6
          }
        }
      },
      lesion_nerveuse = {
        note = "Diagnostic surtout clinique (déficit).",
        irm = {
          {
            calque = "irm_{z}_nerf",
            cr = "Discontinuité du nerf",
            sens = 0.7
          }
        },
        echo = {
          {
            calque = "us_{z}_nerf",
            cr = "Interruption du nerf à l'échographie",
            sens = 0.5
          }
        }
      },
      ecrasement_membre = {
        note = "L'imagerie montre l'œdème musculaire ; le danger est biologique (potassium).",
        scanner = {
          {
            calque = "ct_{z}_oedeme_musculaire",
            cr = "Infiltration et œdème musculaire diffus",
            sens = 0.8
          }
        },
        irm = {
          {
            calque = "irm_{z}_oedeme_musculaire",
            cr = "Œdème musculaire étendu, nécrose débutante",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_{z}_oedeme",
            cr = "Muscles épaissis, perte de l'architecture fibrillaire",
            sens = 0.6
          }
        }
      },
      delabrement_membre = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_fracture_comminutive",
            cr = "Fracture comminutive multifragmentaire",
            sens = 1.0
          },
          {
            calque = "rx_{z}_emphyseme",
            cr = "Air diffus dans les parties molles",
            sens = 1.0
          }
        },
        scanner = {
          {
            calque = "ct_{z}_fracture_comminutive",
            cr = "Fracas osseux, perte de substance des parties molles",
            sens = 1.0
          },
          {
            calque = "ct_{z}_extravasation",
            cr = "Fuite active de contraste",
            sens = 0.6
          }
        }
      },
      amputation = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_amputation",
            cr = "Section osseuse, moignon",
            sens = 1.0
          }
        },
        scanner = {
          {
            calque = "ct_{z}_amputation",
            cr = "Moignon d'amputation",
            sens = 1.0
          }
        }
      },
      plaie_eclat = {
        note = "IRM contre-indiquée (métal).",
        radio = {
          {
            calque = "rx_{z}_eclats",
            cr = "Multiples corps étrangers métalliques radio-opaques",
            sens = 1.0,
            tag = "metal"
          }
        },
        scanner = {
          {
            calque = "ct_{z}_eclats",
            cr = "Multiples fragments métalliques avec artefacts",
            sens = 1.0,
            tag = "metal"
          }
        },
        echo = {
          {
            calque = "us_{z}_corps_etranger",
            cr = "Corps étrangers hyperéchogènes avec cône d'ombre",
            sens = 0.6
          }
        }
      },
      plaie_cuir_chevelu = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_hematome_sc",
            cr = "Hématome épicrânien, pas de lésion intracrânienne",
            sens = 1.0
          }
        }
      },
      tc_leger = {
        note = "Le scanner est normal : c'est le résultat attendu. Il sert à éliminer un hématome.",
        irm = {
          {
            calque = "irm_tete_lesions_axonales",
            cr = "Quelques microsaignements punctiformes",
            sens = 0.2
          }
        }
      },
      tc_grave = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_contusions",
            cr = "Contusions hémorragiques cortico-sous-corticales",
            sens = 1.0
          },
          {
            calque = "ct_tete_oedeme",
            cr = "Œdème cérébral diffus, sillons effacés",
            sens = 0.8
          }
        },
        irm = {
          {
            calque = "irm_tete_lesions_axonales",
            cr = "Lésions axonales diffuses",
            sens = 1.0
          },
          {
            calque = "irm_tete_contusions",
            cr = "Contusions cérébrales multiples",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_tete_onsd",
            cr = "Gaine du nerf optique élargie (supérieure à 5 mm) : hypertension intracrânienne probable",
            sens = 0.8
          }
        }
      },
      fracture_crane = {
        note = "",
        radio = {
          {
            calque = "rx_tete_fracture",
            cr = "Trait de fracture de la voûte",
            sens = 0.7
          }
        },
        scanner = {
          {
            calque = "ct_tete_fracture",
            cr = "Fracture de la voûte crânienne (fenêtre osseuse)",
            sens = 1.0
          },
          {
            calque = "ct_tete_pneumencephalie",
            cr = "Bulles d'air intracrâniennes",
            sens = 0.3
          }
        }
      },
      lesion_cerebrale_majeure = {
        note = "IRM contre-indiquée (projectile).",
        radio = {
          {
            calque = "rx_tete_projectile",
            cr = "Projectile ou fragments métalliques intracrâniens",
            sens = 1.0,
            tag = "metal"
          }
        },
        scanner = {
          {
            calque = "ct_tete_trajet_projectile",
            cr = "Trajet intracérébral, hémorragie et fragments osseux",
            sens = 1.0,
            tag = "metal"
          },
          {
            calque = "ct_tete_oedeme",
            cr = "Œdème cérébral",
            sens = 1.0
          }
        }
      },
      trauma_facial = {
        note = "",
        radio = {
          {
            calque = "rx_tete_fracture_face",
            cr = "Fracture du massif facial ou de la mandibule",
            sens = 0.6
          }
        },
        scanner = {
          {
            calque = "ct_tete_fracture_face",
            cr = "Fractures du massif facial",
            sens = 1.0
          }
        }
      },
      plaie_face = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_parties_molles_face",
            cr = "Plaie et infiltration des parties molles de la face",
            sens = 0.8
          }
        }
      },
      trauma_oculaire = {
        note = "Pas d'échographie appuyée sur un globe ouvert.",
        scanner = {
          {
            calque = "ct_tete_globe",
            cr = "Globe oculaire déformé, hémorragie intra-oculaire",
            sens = 0.8
          }
        },
        echo = {
          {
            calque = "us_tete_globe",
            cr = "Hémorragie du vitré ou décollement de rétine",
            sens = 0.8
          }
        }
      },
      rupture_tympan = {
        note = "Diagnostic à l'otoscope.",
        scanner = {
          {
            calque = "ct_tete_rocher",
            cr = "Comblement de l'oreille moyenne",
            sens = 0.5,
            zone = "tete"
          }
        }
      },
      brulure_va = {
        note = "Diagnostic à la fibroscopie ; l'imagerie est peu utile au début.",
        scanner = {
          {
            calque = "ct_cou_oedeme_va",
            cr = "Épaississement des parties molles laryngées",
            sens = 0.4,
            zone = "cou"
          }
        }
      },
      inhalation_fumees = {
        note = "Imagerie normale : diagnostic clinique et biologique (CO, lactates)."
      },
      plaie_vasculaire_cou = {
        note = "",
        scanner = {
          {
            calque = "ct_cou_extravasation",
            cr = "Fuite de contraste carotidienne ou jugulaire",
            sens = 1.0
          },
          {
            calque = "ct_cou_hematome",
            cr = "Hématome cervical compressif",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_cou_hematome",
            cr = "Hématome cervical avec flux turbulent au Doppler",
            sens = 0.85
          }
        }
      },
      plaie_trachee = {
        note = "",
        radio = {
          {
            calque = "rx_cou_emphyseme",
            cr = "Emphysème sous-cutané cervical et pneumomédiastin",
            sens = 0.8
          }
        },
        scanner = {
          {
            calque = "ct_cou_plaie_trachee",
            cr = "Brèche de la paroi trachéale",
            sens = 0.9
          },
          {
            calque = "ct_cou_emphyseme",
            cr = "Emphysème cervical",
            sens = 1.0
          }
        }
      },
      fracture_larynx = {
        note = "",
        radio = {
          {
            calque = "rx_cou_emphyseme",
            cr = "Emphysème des parties molles du cou",
            sens = 0.6
          }
        },
        scanner = {
          {
            calque = "ct_cou_fracture_larynx",
            cr = "Fracture du cartilage thyroïde ou cricoïde",
            sens = 1.0
          },
          {
            calque = "ct_cou_emphyseme",
            cr = "Emphysème cervical",
            sens = 0.8
          }
        }
      },
      rachis_cervical = {
        note = "Une lésion de moelle sans fracture peut avoir un scanner normal : l'IRM tranche.",
        radio = {
          {
            calque = "rx_cou_fracture_rachis",
            cr = "Fracture-luxation d'une vertèbre cervicale (profil)",
            sens = 0.7
          }
        },
        scanner = {
          {
            calque = "ct_cou_fracture_rachis",
            cr = "Fracture vertébrale cervicale avec recul du mur postérieur",
            sens = 0.85
          }
        },
        irm = {
          {
            calque = "irm_cou_moelle",
            cr = "Contusion médullaire, hypersignal T2",
            sens = 1.0
          },
          {
            calque = "irm_cou_ligaments",
            cr = "Rupture ligamentaire postérieure",
            sens = 0.8
          }
        }
      },
      fracture_cotes = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_fracture_cotes",
            cr = "Fractures costales",
            sens = 0.75
          }
        },
        scanner = {
          {
            calque = "ct_thorax_fracture_cotes",
            cr = "Fractures costales",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_thorax_fracture_cote",
            cr = "Rupture de la corticale costale",
            sens = 0.6
          }
        }
      },
      volet_costal = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_volet",
            cr = "Fractures étagées de plusieurs côtes, double trait",
            sens = 0.9
          }
        },
        scanner = {
          {
            calque = "ct_thorax_fracture_cotes",
            cr = "Volet costal : au moins 3 côtes fracturées en 2 endroits",
            sens = 1.0
          },
          {
            calque = "ct_thorax_contusion",
            cr = "Contusion pulmonaire sous-jacente",
            sens = 0.8
          }
        }
      },
      contusion_pulmonaire = {
        note = "En radio, elle n'apparaît souvent qu'après plusieurs minutes de jeu.",
        radio = {
          {
            calque = "rx_thorax_contusion",
            cr = "Opacité alvéolaire mal limitée",
            sens = 0.7,
            apres_s = 300
          }
        },
        scanner = {
          {
            calque = "ct_thorax_contusion",
            cr = "Plage de condensation et de verre dépoli",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_thorax_lignes_b",
            cr = "Lignes B multiples, condensation sous-pleurale",
            sens = 0.7
          }
        }
      },
      pneumothorax_simple = {
        note = "En radio couchée, la moitié des pneumothorax passent inaperçus.",
        radio = {
          {
            calque = "rx_thorax_pneumothorax",
            cr = "Hyperclarté de l'apex sans trame, ligne pleurale visible",
            sens = 0.5
          }
        },
        scanner = {
          {
            calque = "ct_thorax_pneumothorax",
            cr = "Pneumothorax antérieur",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_thorax_pneumothorax",
            cr = "Absence de glissement pleural, point poumon",
            sens = 0.9
          }
        }
      },
      pneumothorax_ouvert = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_pneumothorax",
            cr = "Pneumothorax",
            sens = 0.8
          },
          {
            calque = "rx_thorax_emphyseme",
            cr = "Emphysème sous-cutané",
            sens = 0.7
          }
        },
        scanner = {
          {
            calque = "ct_thorax_pneumothorax",
            cr = "Pneumothorax",
            sens = 1.0
          },
          {
            calque = "ct_thorax_trajet",
            cr = "Plaie pariétale transfixiante",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_thorax_pneumothorax",
            cr = "Absence de glissement pleural",
            sens = 0.9
          }
        }
      },
      hemothorax = {
        note = "Visible en radio à partir de 300 ml environ ; l'échographie le voit plus tôt.",
        radio = {
          {
            calque = "rx_thorax_hemothorax",
            cr = "Opacité de la base, cul-de-sac émoussé",
            sens = 0.9,
            seuil_ml = 300,
            ref_ml = 1200
          }
        },
        scanner = {
          {
            calque = "ct_thorax_hemothorax",
            cr = "Épanchement pleural de densité sanguine",
            sens = 1.0,
            seuil_ml = 20,
            ref_ml = 1200
          }
        },
        echo = {
          {
            calque = "us_thorax_hemothorax",
            cr = "Épanchement pleural au-dessus de la coupole",
            sens = 0.9,
            seuil_ml = 50,
            ref_ml = 1000
          }
        }
      },
      plaie_cardiaque = {
        note = "",
        scanner = {
          {
            calque = "ct_thorax_hemopericarde",
            cr = "Hémopéricarde",
            sens = 1.0,
            seuil_ml = 30,
            ref_ml = 300
          }
        },
        echo = {
          {
            calque = "us_thorax_epanchement_pericarde",
            cr = "Épanchement péricardique",
            sens = 0.95,
            seuil_ml = 30,
            ref_ml = 300
          }
        }
      },
      contusion_myocardique = {
        note = "Diagnostic à l'ECG et à la troponine.",
        echo = {
          {
            calque = "us_thorax_hypokinesie",
            cr = "Zone du ventricule droit qui se contracte mal",
            sens = 0.5
          }
        }
      },
      commotio_cordis = {
        note = "Aucun signe d'imagerie ; le cœur est structurellement normal."
      },
      asphyxie_traumatique = {
        note = "Diagnostic clinique (pétéchies, cyanose cervico-faciale).",
        scanner = {
          {
            calque = "ct_thorax_contusion",
            cr = "Discrètes contusions pulmonaires",
            sens = 0.3
          }
        }
      },
      poumon_blast = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_opacites_bilaterales",
            cr = "Opacités bilatérales en ailes de papillon",
            sens = 0.8,
            apres_s = 120,
            zone = "thorax"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_verre_depoli",
            cr = "Verre dépoli et condensations bilatérales",
            sens = 1.0,
            zone = "thorax"
          }
        },
        echo = {
          {
            calque = "us_thorax_lignes_b",
            cr = "Lignes B bilatérales",
            sens = 0.8,
            zone = "thorax"
          }
        }
      },
      rupture_aortique = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_mediastin_large",
            cr = "Médiastin élargi, bouton aortique effacé",
            sens = 0.85
          }
        },
        scanner = {
          {
            calque = "ct_thorax_rupture_aorte",
            cr = "Faux anévrisme de l'isthme aortique",
            sens = 1.0
          },
          {
            calque = "ct_thorax_hematome_mediastin",
            cr = "Hématome médiastinal",
            sens = 1.0
          }
        }
      },
      contusion_abdominale = {
        note = "Un scanner normal n'exclut pas une rupture retardée.",
        scanner = {
          {
            calque = "ct_abdomen_infiltration",
            cr = "Infiltration de la graisse mésentérique",
            sens = 0.5
          }
        }
      },
      plaie_abdominale = {
        note = "",
        scanner = {
          {
            calque = "ct_abdomen_trajet",
            cr = "Trajet pariétal pénétrant le péritoine",
            sens = 1.0
          },
          {
            calque = "ct_abdomen_pneumoperitoine",
            cr = "Air libre intrapéritonéal",
            sens = 0.6
          },
          {
            calque = "ct_abdomen_hemoperitoine",
            cr = "Épanchement intrapéritonéal",
            sens = 1.0,
            seuil_ml = 50,
            ref_ml = 1500
          }
        },
        echo = {
          {
            calque = "us_abdomen_morison",
            cr = "Épanchement anéchogène de l'espace de Morison",
            sens = 0.85,
            seuil_ml = 200,
            ref_ml = 1500
          }
        }
      },
      evisceration = {
        note = "Diagnostic évident à l'œil.",
        scanner = {
          {
            calque = "ct_abdomen_evisceration",
            cr = "Anses extériorisées à travers la paroi",
            sens = 1.0
          }
        }
      },
      lesion_foie = {
        note = "",
        scanner = {
          {
            calque = "ct_abdomen_laceration_foie",
            cr = "Lacération hépatique",
            sens = 1.0
          },
          {
            calque = "ct_abdomen_blush_foie",
            cr = "Fuite active de contraste hépatique",
            sens = 0.6
          },
          {
            calque = "ct_abdomen_hemoperitoine",
            cr = "Hémopéritoine",
            sens = 1.0,
            seuil_ml = 50,
            ref_ml = 1500
          }
        },
        echo = {
          {
            calque = "us_abdomen_morison",
            cr = "Épanchement anéchogène de l'espace de Morison",
            sens = 0.85,
            seuil_ml = 200,
            ref_ml = 1500
          }
        }
      },
      lesion_rate = {
        note = "",
        scanner = {
          {
            calque = "ct_abdomen_laceration_rate",
            cr = "Fracture splénique",
            sens = 1.0
          },
          {
            calque = "ct_abdomen_blush_rate",
            cr = "Fuite active de contraste splénique",
            sens = 0.6
          },
          {
            calque = "ct_abdomen_hemoperitoine",
            cr = "Hémopéritoine",
            sens = 1.0,
            seuil_ml = 50,
            ref_ml = 1500
          }
        },
        echo = {
          {
            calque = "us_abdomen_splenorenal",
            cr = "Épanchement de l'espace spléno-rénal",
            sens = 0.85,
            seuil_ml = 200,
            ref_ml = 1500
          }
        }
      },
      lesion_rein = {
        note = "Le rein est rétropéritonéal : l'eFAST est souvent normal.",
        scanner = {
          {
            calque = "ct_abdomen_lesion_rein",
            cr = "Fracture rénale avec hématome périrénal",
            sens = 1.0,
            cote = "hasard"
          }
        },
        echo = {
          {
            calque = "us_abdomen_perirenal",
            cr = "Hématome périrénal",
            sens = 0.4
          }
        }
      },
      perforation_digestive = {
        note = "",
        radio = {
          {
            calque = "rx_abdomen_pneumoperitoine",
            cr = "Croissant gazeux sous les coupoles (pneumopéritoine)",
            sens = 0.6
          }
        },
        scanner = {
          {
            calque = "ct_abdomen_pneumoperitoine",
            cr = "Air libre extradigestif",
            sens = 0.95
          }
        },
        echo = {
          {
            calque = "us_abdomen_douglas",
            cr = "Lame liquidienne peu abondante",
            sens = 0.3
          }
        }
      },
      hemorragie_gros_vaisseaux = {
        note = "Patient presque toujours trop instable pour le scanner.",
        scanner = {
          {
            calque = "ct_abdomen_hematome_retroperitoneal",
            cr = "Hématome rétropéritonéal massif",
            sens = 1.0
          },
          {
            calque = "ct_abdomen_extravasation_aorte",
            cr = "Fuite de contraste aortique ou cave",
            sens = 1.0
          }
        },
        echo = {
          {
            calque = "us_abdomen_morison",
            cr = "Épanchement intra-abdominal abondant",
            sens = 0.7,
            seuil_ml = 300,
            ref_ml = 2000
          },
          {
            calque = "us_abdomen_retroperitoine",
            cr = "Hématome rétropéritonéal autour de l'aorte",
            sens = 0.5
          }
        }
      },
      fracture_bassin_stable = {
        note = "",
        radio = {
          {
            calque = "rx_bassin_fracture_branches",
            cr = "Fracture des branches ilio- et ischio-pubiennes",
            sens = 0.9
          }
        },
        scanner = {
          {
            calque = "ct_bassin_fracture",
            cr = "Fracture du cadre obturateur, anneau pelvien stable",
            sens = 1.0
          }
        }
      },
      fracture_bassin_instable = {
        note = "La ceinture pelvienne réduit l'écart et peut masquer la disjonction sur la radio.",
        radio = {
          {
            calque = "rx_bassin_open_book",
            cr = "Disjonction de la symphyse pubienne et des sacro-iliaques (open book)",
            sens = 1.0
          }
        },
        scanner = {
          {
            calque = "ct_bassin_disjonction",
            cr = "Disjonction pubienne et sacro-iliaque",
            sens = 1.0
          },
          {
            calque = "ct_bassin_hematome",
            cr = "Hématome pelvien",
            sens = 1.0,
            seuil_ml = 100,
            ref_ml = 2000
          },
          {
            calque = "ct_bassin_blush",
            cr = "Fuite active de contraste pelvienne",
            sens = 0.6
          }
        },
        echo = {
          {
            calque = "us_bassin_douglas",
            cr = "Épanchement pelvien",
            sens = 0.5,
            seuil_ml = 300,
            ref_ml = 2000
          }
        }
      },
      lesion_vessie = {
        note = "",
        scanner = {
          {
            calque = "ct_bassin_vessie",
            cr = "Fuite de contraste vésicale au temps tardif",
            sens = 0.9
          }
        },
        echo = {
          {
            calque = "us_bassin_douglas",
            cr = "Épanchement pelvien",
            sens = 0.5
          }
        }
      },
      rachis_dorsolombaire = {
        note = "",
        radio = {
          {
            calque = "rx_{z}_fracture_vertebre",
            cr = "Tassement ou fracture vertébrale",
            sens = 0.7
          }
        },
        scanner = {
          {
            calque = "ct_{z}_fracture_vertebre",
            cr = "Fracture vertébrale avec recul du mur postérieur",
            sens = 1.0
          }
        },
        irm = {
          {
            calque = "irm_{z}_moelle",
            cr = "Compression médullaire, hypersignal T2",
            sens = 1.0
          }
        }
      },
      brulure_1 = {
        note = "Diagnostic clinique."
      },
      brulure_2s = {
        note = "Diagnostic clinique."
      },
      brulure_2p = {
        note = "Diagnostic clinique."
      },
      brulure_3 = {
        note = "Diagnostic clinique."
      },
      brulure_chimique = {
        note = "Diagnostic clinique."
      },
      brulure_oculaire_chimique = {
        note = "Diagnostic clinique (pH des larmes)."
      },
      brulure_electrique = {
        note = "Les lésions profondes sont sous-estimées à la peau ; l'IRM les montre.",
        irm = {
          {
            calque = "irm_jambe_oedeme_musculaire",
            cr = "Nécrose musculaire profonde le long du trajet électrique",
            sens = 0.8,
            zone = "jambe",
            cote = "hasard"
          }
        },
        scanner = {
          {
            calque = "ct_jambe_oedeme_musculaire",
            cr = "Hypodensités musculaires profondes",
            sens = 0.4,
            zone = "jambe",
            cote = "hasard"
          }
        }
      },
      electrisation = {
        note = "Imagerie normale : diagnostic à l'ECG."
      },
      envenimation = {
        note = "",
        echo = {
          {
            calque = "us_jambe_oedeme",
            cr = "Œdème sous-cutané local",
            sens = 0.6,
            zone = "jambe",
            cote = "hasard"
          }
        }
      },
      syndrome_cholinergique = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_encombrement",
            cr = "Encombrement bronchique bilatéral",
            sens = 0.5,
            zone = "thorax"
          }
        }
      },
      irradiation = {
        note = "Aucun signe d'imagerie en temps de jeu."
      },
      noyade = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_opacites_bilaterales",
            cr = "Opacités alvéolaires bilatérales",
            sens = 0.7,
            zone = "thorax"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_verre_depoli",
            cr = "Verre dépoli bilatéral",
            sens = 1.0,
            zone = "thorax"
          }
        },
        echo = {
          {
            calque = "us_thorax_lignes_b",
            cr = "Lignes B bilatérales",
            sens = 0.85,
            zone = "thorax"
          }
        }
      },
      pneumothorax_compressif = {
        note = "Diagnostic clinique : l'exsufflation ne doit pas attendre l'image.",
        radio = {
          {
            calque = "rx_thorax_pneumothorax_compressif",
            cr = "Hémithorax hyperclair, coupole abaissée",
            sens = 1.0,
            zone = "thorax"
          },
          {
            calque = "rx_thorax_deviation_mediastin",
            cr = "Déviation du médiastin du côté opposé",
            sens = 1.0,
            zone = "thorax"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_pneumothorax_compressif",
            cr = "Pneumothorax complet compressif",
            sens = 1.0,
            zone = "thorax"
          }
        },
        echo = {
          {
            calque = "us_thorax_pneumothorax",
            cr = "Absence de glissement pleural sur tout l'hémithorax",
            sens = 0.95,
            zone = "thorax"
          }
        }
      },
      hemothorax_massif = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_hemothorax_massif",
            cr = "Opacité de tout l'hémithorax",
            sens = 1.0,
            zone = "thorax",
            ref_ml = 1500
          }
        },
        scanner = {
          {
            calque = "ct_thorax_hemothorax",
            cr = "Hémothorax de grande abondance",
            sens = 1.0,
            zone = "thorax",
            ref_ml = 1200
          }
        },
        echo = {
          {
            calque = "us_thorax_hemothorax",
            cr = "Épanchement pleural massif",
            sens = 1.0,
            zone = "thorax",
            ref_ml = 1000
          }
        }
      },
      tamponnade = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_silhouette",
            cr = "Silhouette cardiaque élargie",
            sens = 0.2,
            zone = "thorax"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_hemopericarde",
            cr = "Hémopéricarde compressif",
            sens = 1.0,
            zone = "thorax"
          }
        },
        echo = {
          {
            calque = "us_thorax_tamponnade",
            cr = "Épanchement péricardique avec collapsus diastolique du ventricule droit",
            sens = 0.95,
            zone = "thorax"
          }
        }
      },
      hematome_extradural = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_hed",
            cr = "Lentille biconvexe hyperdense contre la voûte (hématome extradural)",
            sens = 1.0,
            zone = "tete"
          }
        },
        irm = {
          {
            calque = "irm_tete_hematome",
            cr = "Hématome extradural",
            sens = 1.0,
            zone = "tete"
          }
        },
        echo = {
          {
            calque = "us_tete_onsd",
            cr = "Gaine du nerf optique élargie",
            sens = 0.7,
            zone = "tete"
          }
        }
      },
      hematome_sous_dural = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_hsd",
            cr = "Croissant hyperdense le long de l'hémisphère (hématome sous-dural aigu)",
            sens = 1.0,
            zone = "tete"
          }
        },
        irm = {
          {
            calque = "irm_tete_hematome",
            cr = "Hématome sous-dural",
            sens = 1.0,
            zone = "tete"
          }
        },
        echo = {
          {
            calque = "us_tete_onsd",
            cr = "Gaine du nerf optique élargie",
            sens = 0.7,
            zone = "tete"
          }
        }
      },
      engagement = {
        note = "",
        scanner = {
          {
            calque = "ct_tete_deviation",
            cr = "Déviation de la ligne médiane",
            sens = 1.0,
            zone = "tete"
          },
          {
            calque = "ct_tete_citernes",
            cr = "Citernes de la base effacées",
            sens = 1.0,
            zone = "tete"
          }
        },
        echo = {
          {
            calque = "us_tete_onsd",
            cr = "Gaine du nerf optique très élargie",
            sens = 0.9,
            zone = "tete"
          }
        }
      },
      convulsions = {
        note = "Pas de signe propre ; l'imagerie montre la cause éventuelle."
      },
      obstruction_va = {
        note = "Diagnostic clinique."
      },
      ["oedeme_laryngé"] = {
        note = "",
        scanner = {
          {
            calque = "ct_cou_oedeme_va",
            cr = "Œdème laryngé obstructif",
            sens = 0.8,
            zone = "cou"
          }
        }
      },
      arret_respiratoire = {
        note = "Diagnostic clinique."
      },
      hypoxie_grave = {
        note = "Diagnostic clinique et saturation ; l'imagerie montre la cause."
      },
      choc_neurogenique = {
        note = "Diagnostic clinique ; l'imagerie montre la lésion du rachis."
      },
      aggravation_medullaire = {
        note = "",
        irm = {
          {
            calque = "irm_{z}_moelle_etendue",
            cr = "Hypersignal médullaire étendu, hématomyélie",
            sens = 1.0
          }
        }
      },
      embolie_gazeuse = {
        note = "",
        scanner = {
          {
            calque = "ct_thorax_air_vasculaire",
            cr = "Air dans les cavités cardiaques droites",
            sens = 0.9,
            zone = "thorax"
          },
          {
            calque = "ct_tete_air_vasculaire",
            cr = "Bulles d'air dans les vaisseaux cérébraux",
            sens = 0.5,
            zone = "tete"
          }
        },
        echo = {
          {
            calque = "us_thorax_bulles",
            cr = "Bulles hyperéchogènes dans les cavités droites",
            sens = 0.8,
            zone = "thorax"
          }
        }
      },
      embolie_graisseuse = {
        note = "",
        irm = {
          {
            calque = "irm_tete_ciel_etoile",
            cr = "Multiples petits hypersignaux en diffusion (ciel étoilé)",
            sens = 0.9,
            zone = "tete"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_verre_depoli",
            cr = "Verre dépoli bilatéral",
            sens = 0.6,
            zone = "thorax"
          }
        }
      },
      syndrome_compartimental = {
        note = "Diagnostic clinique ou par mesure de pression ; ne pas attendre l'imagerie.",
        irm = {
          {
            calque = "irm_{z}_oedeme_musculaire",
            cr = "Œdème musculaire d'une loge",
            sens = 0.6
          }
        }
      },
      crush_syndrome = {
        note = "Diagnostic biologique et ECG."
      },
      choc_brule = {
        note = "Diagnostic clinique."
      },
      compartiment_brule = {
        note = "Diagnostic clinique."
      },
      intox_cyanure_grave = {
        note = "Diagnostic clinique et biologique."
      },
      anaphylaxie = {
        note = "Diagnostic clinique."
      },
      detresse_toxique = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_opacites_bilaterales",
            cr = "Opacités alvéolaires bilatérales",
            sens = 0.6,
            zone = "thorax"
          }
        }
      },
      rhabdomyolyse = {
        note = "Diagnostic biologique (CPK, urines)."
      },
      oap_noyade = {
        note = "",
        radio = {
          {
            calque = "rx_thorax_opacites_bilaterales",
            cr = "Œdème pulmonaire : opacités alvéolaires bilatérales",
            sens = 0.9,
            zone = "thorax"
          }
        },
        scanner = {
          {
            calque = "ct_thorax_verre_depoli",
            cr = "Verre dépoli bilatéral",
            sens = 1.0,
            zone = "thorax"
          }
        },
        echo = {
          {
            calque = "us_thorax_lignes_b",
            cr = "Lignes B bilatérales confluentes",
            sens = 0.95,
            zone = "thorax"
          }
        }
      },
      hypothermie = {
        note = "Diagnostic au thermomètre."
      },
      hemorragie_interne_retardee = {
        note = "",
        scanner = {
          {
            calque = "ct_abdomen_laceration_rate",
            cr = "Rupture secondaire d'un hématome splénique",
            sens = 1.0,
            zone = "abdomen"
          },
          {
            calque = "ct_abdomen_hemoperitoine",
            cr = "Hémopéritoine",
            sens = 1.0,
            zone = "abdomen",
            seuil_ml = 50,
            ref_ml = 1500
          }
        },
        echo = {
          {
            calque = "us_abdomen_splenorenal",
            cr = "Épanchement spléno-rénal",
            sens = 0.85,
            zone = "abdomen",
            seuil_ml = 200,
            ref_ml = 1500
          }
        }
      },
      choc_septique = {
        note = "Diagnostic clinique ; l'imagerie montre la perforation responsable."
      },
      acr_fv = {
        note = "Échographie cardiaque pendant la réanimation, sans interrompre le massage plus de 10 s.",
        echo = {
          {
            calque = "us_thorax_fibrillation",
            cr = "Mouvements désordonnés des parois, pas de contraction efficace",
            sens = 0.9,
            zone = "thorax"
          }
        }
      },
      acr_aesp = {
        note = "",
        echo = {
          {
            calque = "us_thorax_aesp",
            cr = "Contractions faibles sans pouls (pseudo-AESP) ou absence de contraction",
            sens = 0.9,
            zone = "thorax"
          }
        }
      },
      acr_asystolie = {
        note = "",
        echo = {
          {
            calque = "us_thorax_immobile",
            cr = "Cœur immobile",
            sens = 1.0,
            zone = "thorax"
          }
        }
      }
    },
    normal = {
      radio = {
        tete = "Pas de fracture visible de la voûte ni de la face.",
        cou = "Alignement vertébral cervical conservé.",
        thorax = "Poumons bien aérés, pas d'épanchement visible, médiastin de taille normale.",
        abdomen = "Pas d'air sous les coupoles, rachis lombaire aligné.",
        bassin = "Anneau pelvien continu, pas de fracture.",
        bras = "Pas de fracture ni de luxation.",
        jambe = "Pas de fracture ni de luxation."
      },
      scanner = {
        tete = "Pas d'hématome, pas d'effet de masse, pas de fracture.",
        cou = "Rachis cervical sans fracture, axes vasculaires perméables.",
        thorax = "Pas de pneumothorax, pas d'épanchement, aorte normale.",
        abdomen = "Pas d'épanchement, organes pleins sans lésion.",
        bassin = "Anneau pelvien intact, pas d'hématome.",
        bras = "Os et parties molles sans anomalie.",
        jambe = "Os et parties molles sans anomalie."
      },
      irm = {
        tete = "Parenchyme cérébral normal.",
        cou = "Moelle cervicale de signal normal, ligaments continus.",
        thorax = "Moelle dorsale de signal normal.",
        abdomen = "Cône médullaire et rachis lombaire normaux.",
        bras = "Os, ligaments et muscles normaux.",
        jambe = "Os, ligaments et muscles normaux."
      },
      echo = {
        tete = "Gaine du nerf optique de diamètre normal.",
        cou = "Axes vasculaires du cou sans hématome.",
        thorax = "Glissement pleural présent des deux côtés, pas d'épanchement pleural ni péricardique.",
        abdomen = "Pas d'épanchement dans Morison, le spléno-rénal ni le Douglas.",
        bassin = "Pas d'épanchement pelvien.",
        bras = "Parties molles sans collection.",
        jambe = "Parties molles sans collection."
      }
    }
  }
}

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
