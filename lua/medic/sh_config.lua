--[[---------------------------------------------------------------------------
  Thefern's Medic Mod : configuration
  Modifiez ce fichier (ou surchargez MEDIC.Config dans un fichier
  lua/medic_config_perso.lua chargé après l'addon, voir le README).
  Toutes les durées sont en secondes de jeu.
-----------------------------------------------------------------------------]]
MEDIC = MEDIC or {}
MEDIC.Config = MEDIC.Config or {}
local C = MEDIC.Config

-- Langue : "fr" ou "en"
C.Langue = "fr"

---------------------------------------------------------------------------
-- Dégâts et mort
---------------------------------------------------------------------------
-- Part des dégâts appliquée aux points de vie GMod. 0 = les PV ne baissent jamais,
-- c'est le moteur médical qui décide de l'inconscience, de l'arrêt cardiaque et de la mort.
C.MultDegatsPV = 0
-- Les PV affichés reflètent l'état du patient (volume sanguin, conscience).
C.SyncPV = true
-- Dégâts minimum pour tirer des blessures (évite les égratignures à chaque contact).
C.DegatsMin = 2
-- Dégâts de chute réalistes (vitesse d'impact), sinon valeur GMod.
C.ChuteRealiste = true
-- Ne pas gérer ces entités attaquantes (ex : admin qui tape avec un outil de test).
C.AttaquantsIgnores = {}

-- Balle dans la tête : "toutes" (toute arme), "sniper" (DMG_SNIPER ou dégâts >= SeuilSniper), "aucune"
-- Quand la règle s'applique, la balle est "incompatible avec la vie" avec la chance donnée :
-- arrêt cardiaque immédiat, réanimation impossible (le RP de l'intervention reste jouable).
C.BalleTeteMortelle = "sniper"
C.BalleTeteChance = 0.9
C.SeuilSniper = 80

-- Arrêt cardiaque : mort après ce temps cumulé de "souffrance cérébrale".
-- Sans massage, chaque seconde compte 1 ; avec massage de qualité, 0,2.
C.ACRDelaiMort = 600
-- Durée maximale d'une réanimation avant décès, même avec massage.
C.ACRDureeMax = 2400
-- Délai avant que le joueur inconscient puisse abandonner (réapparaître). 0 = jamais.
C.DelaiAbandon = 300
-- Que faire à la mort : "kill" (ply:Kill, réapparition normale)
C.ActionMort = "kill"

---------------------------------------------------------------------------
-- Rythme du jeu
---------------------------------------------------------------------------
-- Multiplie tous les délais de complication (2 = deux fois plus lent).
C.EchelleTemps = 1.0
-- Multiplie tous les saignements (0.5 = deux fois plus lent).
C.EchelleSaignement = 1.0
-- Fréquence du moteur physiologique (secondes).
C.Tick = 1
-- Guérison spontanée des blessures dont le saignement est arrêté, par gravité (nil = jamais).
C.GuerisonSpontanee = { [1] = 600, [2] = 1800 }
-- Régénération sanguine naturelle (ml/min). 0 = aucune, il faut transfuser.
C.RegenerationSang = 0
-- Nombre maximum de blessures actives par patient.
C.MaxBlessures = 40

---------------------------------------------------------------------------
-- Soins
---------------------------------------------------------------------------
-- Distance maximale soignant-patient (unités).
C.DistanceSoin = 110
-- Les joueurs peuvent se soigner eux-mêmes pour ces gestes (vide = jamais).
C.AutoSoin = {
  compression_manuelle = true, pansement_compressif = true, garrot = true,
  pansement_hemostatique = true, paracetamol = true,
}
-- QTE : chaque action est une suite de petites épreuves à la souris au lieu d'une simple attente.
-- false = ancienne barre de progression.
C.QTE = true
-- Part de la durée du geste qui reste une attente (répartie entre les épreuves). 0 = que des QTE.
C.QTEPartAttente = 0.3
-- Vitesse des épreuves (1 = normal, 1.5 = plus dur, 0.7 = plus facile).
C.QTEDifficulte = 1
-- Nombre d'épreuves ratées avant que le geste échoue.
C.QTEEchecsMax = 3
-- Les gestes continus (MCE, BAVU, compression) sont efficaces selon le rythme du soignant.
C.QTERythme = true
-- Débriefing envoyé aux soignants à la fin d'une intervention (décès, bloc, soin complet).
C.Debriefing = true
-- Le blessé (joueur) reçoit aussi le débriefing.
C.DebriefVictime = false
-- Sensibilité du viseur pendant la roue et les QTE.
C.SensibiliteSouris = 1
-- Durée des gestes (secondes). Non listé = 5 s.
C.DureeGestes = {
  compression_manuelle = 2, pansement_compressif = 10, pansement_hemostatique = 15, garrot = 8,
  garrot_jonctionnel = 15, ceinture_pelvienne = 15, pansement_3_cotes = 8, exsufflation_aiguille = 10,
  thoracostomie_doigt = 25, drainage_thoracique = 45, pericardiocentese = 30, collier_cervical = 10,
  matelas_coquille = 30, attelle = 15, attelle_traction = 25, refroidissement = 10, lavage_abondant = 15,
  champ_humide = 8, couverture_survie = 6, lva = 3, aspiration = 6, canule_guedel = 4, pls = 6,
  o2_mhc = 5, bavu = 2, iot = 25, cricothyroidotomie = 40, mce = 1, defibrillation = 1, vvp = 12,
  vio = 8, decontamination = 30, bloc = 60, scope = 8, electrodes_defib = 6, capno = 4,
  sonde_temp = 3, retirer = 3,
}
-- Exige l'arme correspondante pour soigner (sac médical, DAE...).
C.ExigerArme = true
-- Capacités données par chaque arme. "*" = tout.
C.CapacitesArmes = {
  weapon_medic_sac = { ["*"] = true },
  weapon_medic_dae = { bilan = true, mce = true, bavu = true, pls = true, lva = true, electrodes_defib = true,
                       defibrillation = true, compression_manuelle = true },
}
-- Mode du défibrillateur du sac : "manuel" (manuel + DAE) ou "dae" (DAE seulement).
C.DefibSac = "manuel"

---------------------------------------------------------------------------
-- Imagerie
---------------------------------------------------------------------------
C.ImagerieCompteRendu = true      -- false : les joueurs doivent lire les images eux-mêmes
C.IRMMetalAccident = false        -- true : forcer une IRM avec métal aggrave le patient au lieu de refuser
C.ImagerieCooldown = 5
C.ImagerieEchelleDelais = 1.0     -- 0.25 = examens 4x plus rapides
-- Modèles des appareils (accessoires HL2 par défaut, remplaçables)
-- Modèle des mannequins de test
C.ModeleMannequin = "models/player/group01/male_07.mdl"
C.Modeles = {
  medic_radio   = "models/props_lab/reciever_cart.mdl",
  medic_scanner = "models/props_wasteland/laundry_washer001a.mdl",
  medic_irm     = "models/props_wasteland/laundry_washer003.mdl",
  medic_bloc    = "models/props_c17/furnituretable001a.mdl",
}
C.DistanceAppareil = 150

---------------------------------------------------------------------------
-- Ressenti du blessé
---------------------------------------------------------------------------
C.EffetsEcran = true
C.SonsCoeur = true
C.Notifications = true   -- messages "vous avez du mal à respirer"...
C.VitesseBoiterie = 0.55 -- multiplicateur de vitesse avec une jambe blessée
C.Ragdoll = true         -- le patient inconscient ou immobilisé tombe au sol (ragdoll)

---------------------------------------------------------------------------
-- Scope
---------------------------------------------------------------------------
C.PNIAutoIntervalle = 180
C.PNIDuree = 18
C.AlarmesSonores = true
C.Alarmes = {
  fc_bas = 45, fc_haut = 140, spo2_bas = 90, tas_bas = 90, tas_haut = 180, fr_bas = 8, fr_haut = 30, etco2_bas = 25,
}

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
-- Groupes autorisés à utiliser les commandes medic_* (soin complet, infliger une blessure...).
C.GroupesAdmin = { superadmin = true, admin = true }

-- ID Workshop du contenu (images, sons). nil = les fichiers sont envoyés directement par le serveur (FastDL).
C.WorkshopID = nil
