# -*- coding: utf-8 -*-
# Imagerie médicale : examens, vues (images de base), ancres, calques, et signes d'imagerie par blessure.
# Importé par gen.py, qui l'ajoute à MEDIC.Data.imagerie (Lua) et à medic_blessures.json.
#
# Conventions
#  - Coordonnées normalisées 0..1 sur l'image de base (512 x 512), origine en haut à gauche.
#  - Radio, scanner, IRM : convention radiologique, le côté DROIT du patient est à GAUCHE de l'image.
#    Les ancres latérales sont données pour le côté droit (D) ; pour G le client fait x' = 1 - x - w et retourne le calque.
#  - "{z}" dans un id de calque = zone de la blessure ; "{c}" = côté (D/G). Un calque absent pour une zone est ignoré.
#  - Une blessure de zone "global" n'a d'image que pour les signes qui portent leur propre "zone".

EXAMENS = {
 "echo": dict(nom="Échographie / eFAST", lieux=["terrain","hopital"], niveau_min="infirmier",
              mult_niveau={"medecin":1.0,"infirmier":0.7}, acquisition=20, lecture=0, efast=60,
              patient_instable_ok=True, metal_ok=True, distance_max=120,
              zones={"tete":["onsd"],"cou":["cou"],"thorax":["pericarde","pleural"],
                     "abdomen":["morison","splenorenal","pelvien"],"bassin":["pelvien"],"bras":["membre"],"jambe":["membre"]},
              note="Seul examen de terrain. Faisable pendant la réanimation. Dépend de l'opérateur."),
 "radio": dict(nom="Radiographie", lieux=["hopital"], niveau_min="infirmier", mult_niveau={},
              acquisition=45, lecture=15, patient_instable_ok=True, metal_ok=True, distance_max=120,
              zones={"tete":["face"],"cou":["profil"],"thorax":["face"],"abdomen":["face"],"bassin":["face"],"bras":["face"],"jambe":["face"]},
              note="Salle de radio ou appareil mobile au déchocage. Patient couché : pneumothorax souvent manqué."),
 "scanner": dict(nom="Scanner (TDM injectée)", lieux=["hopital"], niveau_min="medecin", mult_niveau={},
              acquisition=90, lecture=60, patient_instable_ok=False, metal_ok=True, distance_max=120,
              zones={"tete":["axial_haut","axial_base"],"cou":["sagittal"],"thorax":["axial_haut","axial_bas"],
                     "abdomen":["axial_haut","axial_bas"],"bassin":["axial"],"bras":["coronal"],"jambe":["coronal"]},
              fenetres=["parenchyme","os","poumon"], bodyscan=["tete","cou","thorax","abdomen","bassin"],
              note="Examen de référence du polytraumatisé stabilisé (TAS >= 90)."),
 "irm": dict(nom="IRM", lieux=["hopital"], niveau_min="medecin", mult_niveau={},
              acquisition=300, lecture=60, patient_instable_ok=False, metal_ok=False, distance_max=120,
              zones={"tete":["axial"],"cou":["sagittal"],"thorax":["sagittal"],"abdomen":["sagittal"],"bras":["coronal"],"jambe":["coronal"]},
              note="Thorax et abdomen : seul le rachis et la moelle sont lus. Refusée si métal (projectile, éclats)."),
}
REGLES = dict(tas_min_instable=90, ml_alpha_min=0.25, jitter_px=10, sensibilite_memorisee=True)

# Ancres par base "examen/zone/vue" : nom -> [x, y, w, h] (côté droit du patient pour les ancres latérales)
ANCRES = {
 "radio/tete/face":   dict(voute=[0.30,0.08,0.40,0.30], face=[0.30,0.45,0.40,0.35], cerveau=[0.30,0.12,0.40,0.35]),
 "radio/cou/profil":  dict(rachis=[0.42,0.15,0.18,0.70], parties_molles=[0.55,0.15,0.25,0.70], larynx=[0.62,0.35,0.15,0.20]),
 "radio/thorax/face": dict(hemithorax=[0.12,0.10,0.36,0.70], apex=[0.15,0.08,0.30,0.18], base=[0.12,0.62,0.36,0.20],
                           cotes=[0.08,0.25,0.18,0.45], mediastin=[0.40,0.08,0.20,0.45], coeur=[0.38,0.45,0.32,0.30],
                           parties_molles=[0.02,0.15,0.16,0.60], poumons=[0.10,0.10,0.80,0.70], trachee=[0.46,0.00,0.08,0.30]),
 "radio/abdomen/face":dict(coupoles=[0.10,0.02,0.80,0.15], abdomen=[0.10,0.10,0.80,0.75], rachis=[0.44,0.05,0.12,0.85]),
 "radio/bassin/face": dict(cadre=[0.12,0.25,0.76,0.55], branches=[0.30,0.55,0.18,0.22], symphyse=[0.44,0.58,0.12,0.18],
                           sacro_iliaque=[0.30,0.25,0.14,0.25], parties_molles=[0.10,0.20,0.80,0.70]),
 "radio/bras/face":   dict(diaphyse=[0.40,0.25,0.20,0.40], articulation=[0.38,0.05,0.24,0.18], parties_molles=[0.30,0.15,0.40,0.70], moignon=[0.35,0.55,0.30,0.25]),
 "radio/jambe/face":  dict(diaphyse=[0.40,0.30,0.20,0.40], femur=[0.38,0.05,0.24,0.45], articulation=[0.36,0.45,0.28,0.15], parties_molles=[0.28,0.10,0.44,0.80], moignon=[0.35,0.55,0.30,0.25]),
 "scanner/tete/axial_haut": dict(voute_hemi=[0.12,0.08,0.38,0.84], parenchyme_hemi=[0.18,0.14,0.32,0.72], ligne_mediane=[0.45,0.10,0.10,0.80], cerveau=[0.15,0.12,0.70,0.76], scalp=[0.05,0.02,0.45,0.40]),
 "scanner/tete/axial_base": dict(face=[0.25,0.05,0.50,0.40], orbite=[0.28,0.12,0.18,0.16], rocher=[0.18,0.48,0.20,0.15], citernes=[0.40,0.45,0.20,0.20], cerveau=[0.15,0.30,0.70,0.60]),
 "scanner/cou/sagittal":    dict(rachis=[0.45,0.10,0.18,0.80], moelle=[0.52,0.10,0.06,0.80], larynx=[0.25,0.30,0.18,0.25], vaisseaux=[0.30,0.20,0.20,0.60], parties_molles=[0.15,0.10,0.30,0.80]),
 "scanner/thorax/axial_haut": dict(poumon=[0.08,0.15,0.40,0.70], plevre_ant=[0.12,0.15,0.34,0.25], aorte=[0.48,0.38,0.14,0.14], mediastin=[0.40,0.30,0.22,0.35], cotes=[0.04,0.10,0.18,0.80], parties_molles=[0.02,0.08,0.20,0.84], rachis=[0.44,0.70,0.12,0.14]),
 "scanner/thorax/axial_bas":  dict(poumon=[0.08,0.15,0.40,0.70], plevre_post=[0.10,0.60,0.38,0.25], coeur=[0.34,0.20,0.36,0.40], pericarde=[0.32,0.18,0.40,0.44], cotes=[0.04,0.10,0.18,0.80], parties_molles=[0.02,0.08,0.20,0.84], rachis=[0.44,0.70,0.12,0.14], poumons=[0.06,0.15,0.88,0.70]),
 "scanner/abdomen/axial_haut": dict(foie=[0.08,0.15,0.42,0.55], rate=[0.62,0.25,0.26,0.35], hemoperitoine=[0.06,0.10,0.88,0.75], air_libre=[0.30,0.06,0.40,0.12], parties_molles=[0.02,0.05,0.96,0.90], rachis=[0.44,0.68,0.12,0.16], aorte=[0.46,0.58,0.10,0.10]),
 "scanner/abdomen/axial_bas":  dict(rein=[0.18,0.45,0.20,0.28], retroperitoine=[0.30,0.45,0.40,0.30], hemoperitoine=[0.06,0.20,0.88,0.65], anses=[0.25,0.15,0.50,0.40], trajet=[0.20,0.10,0.40,0.50], parties_molles=[0.02,0.05,0.96,0.90], rachis=[0.44,0.68,0.12,0.16]),
 "scanner/bassin/axial":    dict(cadre=[0.10,0.20,0.80,0.60], hematome_pelvien=[0.25,0.30,0.50,0.40], vessie=[0.38,0.25,0.24,0.22], vaisseaux_iliaques=[0.22,0.30,0.18,0.20], parties_molles=[0.02,0.05,0.96,0.90], rachis=[0.42,0.65,0.16,0.18]),
 "scanner/bras/coronal":    dict(diaphyse=[0.40,0.25,0.20,0.40], articulation=[0.38,0.05,0.24,0.18], parties_molles=[0.28,0.10,0.44,0.80], moignon=[0.35,0.55,0.30,0.25]),
 "scanner/jambe/coronal":   dict(diaphyse=[0.40,0.30,0.20,0.40], femur=[0.38,0.05,0.24,0.45], articulation=[0.36,0.45,0.28,0.15], parties_molles=[0.28,0.10,0.44,0.80], moignon=[0.35,0.55,0.30,0.25]),
 "irm/tete/axial":     dict(cerveau=[0.15,0.12,0.70,0.76], voute_hemi=[0.12,0.08,0.38,0.84]),
 "irm/cou/sagittal":   dict(moelle=[0.50,0.10,0.08,0.80], ligaments=[0.42,0.10,0.24,0.80], rachis=[0.42,0.10,0.24,0.80]),
 "irm/thorax/sagittal":dict(moelle=[0.50,0.05,0.08,0.90], rachis=[0.42,0.05,0.24,0.90]),
 "irm/abdomen/sagittal":dict(moelle=[0.50,0.05,0.08,0.70], rachis=[0.42,0.05,0.24,0.90]),
 "irm/bras/coronal":   dict(diaphyse=[0.40,0.25,0.20,0.40], articulation=[0.36,0.05,0.28,0.20], muscles=[0.28,0.15,0.44,0.70], nerf=[0.46,0.10,0.08,0.80]),
 "irm/jambe/coronal":  dict(diaphyse=[0.40,0.30,0.20,0.40], articulation=[0.34,0.42,0.32,0.20], muscles=[0.28,0.15,0.44,0.70], nerf=[0.46,0.10,0.08,0.80]),
 # Échographie : chaque fenêtre est une image en secteur ; pas de miroir (le côté est écrit sur l'image)
 "echo/tete/onsd":       dict(gaine=[0.42,0.35,0.16,0.45], globe=[0.25,0.05,0.50,0.35]),
 "echo/cou/cou":         dict(vaisseaux=[0.25,0.35,0.50,0.30], parties_molles=[0.10,0.10,0.80,0.35]),
 "echo/thorax/pericarde":dict(pericarde=[0.18,0.25,0.64,0.55], cavites_droites=[0.25,0.30,0.25,0.25], coeur=[0.25,0.30,0.50,0.45]),
 "echo/thorax/pleural":  dict(ligne_pleurale=[0.10,0.35,0.80,0.08], sous_pleural=[0.10,0.43,0.80,0.45], cul_de_sac=[0.15,0.45,0.70,0.40], cote=[0.10,0.20,0.25,0.15]),
 "echo/abdomen/morison": dict(espace=[0.30,0.40,0.40,0.10], foie=[0.10,0.10,0.55,0.40], rein=[0.35,0.50,0.40,0.30], retro=[0.40,0.70,0.40,0.20]),
 "echo/abdomen/splenorenal": dict(espace=[0.30,0.38,0.40,0.10], rate=[0.10,0.10,0.50,0.35], rein=[0.35,0.50,0.40,0.30]),
 "echo/abdomen/pelvien": dict(douglas=[0.30,0.55,0.40,0.25], vessie=[0.25,0.15,0.50,0.40]),
 "echo/bassin/pelvien":  dict(douglas=[0.30,0.55,0.40,0.25], vessie=[0.25,0.15,0.50,0.40]),
 "echo/bras/membre":     dict(parties_molles=[0.10,0.15,0.80,0.40], corticale=[0.10,0.60,0.80,0.10], ligament=[0.30,0.30,0.40,0.20], nerf=[0.35,0.35,0.30,0.12]),
 "echo/jambe/membre":    dict(parties_molles=[0.10,0.15,0.80,0.40], corticale=[0.10,0.60,0.80,0.10], ligament=[0.30,0.30,0.40,0.20], nerf=[0.35,0.35,0.30,0.12]),
}

# Calques : id -> dict(base, ancre, lat (latéralisé), var (nb de variantes), mode, fen (fenêtre scanner), anim)
#  mode : "alpha" (PNG avec transparence, défaut) | "add" (éclaircit : os, contraste, sang au scanner) | "mul" (assombrit : air en radio)
#  anim (échographie) : effet appliqué à la boucle animée de la base
CALQUES = {}
def K(id, base, ancre, lat=False, var=1, mode="alpha", fen=None, anim=None):
    assert ancre in ANCRES[base], (id, base, ancre)
    CALQUES[id] = dict(base=base, ancre=ancre, lat=lat, var=var, mode=mode, fen=fen, anim=anim)
def KZ(fmt, zones, vue_par_zone, ancre, **kw):
    for z in zones:
        exam = fmt.split("_")[0]; exam = {"rx":"radio","ct":"scanner","irm":"irm","us":"echo"}[exam]
        K(fmt.replace("{z}", z), "%s/%s/%s" % (exam, z, vue_par_zone[z] if isinstance(vue_par_zone, dict) else vue_par_zone), ancre, **kw)

MEMBRES = ["bras","jambe"]
TOUTES = ["tete","cou","thorax","abdomen","bassin","bras","jambe"]
RX_V = {z: EXAMENS["radio"]["zones"][z][0] for z in TOUTES}
CT_PM = {"tete":"axial_haut","cou":"sagittal","thorax":"axial_haut","abdomen":"axial_bas","bassin":"axial","bras":"coronal","jambe":"coronal"}
CT_PM_ANCRE = {"tete":"scalp","cou":"parties_molles","thorax":"parties_molles","abdomen":"parties_molles","bassin":"parties_molles","bras":"parties_molles","jambe":"parties_molles"}

# --- Génériques (toutes zones / membres) ---
for z in TOUTES:
    K("ct_%s_hematome_sc" % z, "scanner/%s/%s" % (z, CT_PM[z]), CT_PM_ANCRE[z], lat=True, var=3, fen="parenchyme")
    K("ct_%s_trajet" % z, "scanner/%s/%s" % (z, CT_PM[z]), CT_PM_ANCRE[z], lat=True, var=3, fen="parenchyme")
    K("ct_%s_eclats" % z, "scanner/%s/%s" % (z, CT_PM[z]), CT_PM_ANCRE[z], lat=True, var=3, mode="add")
    K("ct_%s_projectile" % z, "scanner/%s/%s" % (z, CT_PM[z]), CT_PM_ANCRE[z], lat=True, var=3, mode="add")
for z in ["cou","thorax","abdomen","bassin","bras","jambe"]:
    a = {"cou":"parties_molles","thorax":"parties_molles","abdomen":"abdomen","bassin":"parties_molles","bras":"parties_molles","jambe":"parties_molles"}[z]
    K("rx_%s_eclats" % z, "radio/%s/%s" % (z, RX_V[z]), a, lat=True, var=3, mode="add")
    K("rx_%s_projectile" % z, "radio/%s/%s" % (z, RX_V[z]), a, lat=True, var=3, mode="add")
    K("rx_%s_emphyseme" % z, "radio/%s/%s" % (z, RX_V[z]), a, lat=True, var=2, mode="mul")
K("rx_tete_eclats", "radio/tete/face", "face", lat=True, var=3, mode="add")
K("rx_tete_projectile", "radio/tete/face", "cerveau", lat=True, var=3, mode="add")
for z in MEMBRES:
    K("rx_%s_fracture" % z, "radio/%s/face" % z, "diaphyse", lat=True, var=3)
    K("rx_%s_fracture_comminutive" % z, "radio/%s/face" % z, "diaphyse", lat=True, var=2)
    K("rx_%s_luxation" % z, "radio/%s/face" % z, "articulation", lat=True, var=2)
    K("rx_%s_amputation" % z, "radio/%s/face" % z, "moignon", lat=True, var=2)
    K("ct_%s_fracture" % z, "scanner/%s/coronal" % z, "diaphyse", lat=True, var=3, fen="os")
    K("ct_%s_fracture_comminutive" % z, "scanner/%s/coronal" % z, "diaphyse", lat=True, var=2, fen="os")
    K("ct_%s_luxation" % z, "scanner/%s/coronal" % z, "articulation", lat=True, var=2, fen="os")
    K("ct_%s_amputation" % z, "scanner/%s/coronal" % z, "moignon", lat=True, var=2)
    K("ct_%s_extravasation" % z, "scanner/%s/coronal" % z, "parties_molles", lat=True, var=3, mode="add", fen="parenchyme")
    K("ct_%s_hematome_profond" % z, "scanner/%s/coronal" % z, "parties_molles", lat=True, var=2, fen="parenchyme")
    K("ct_%s_oedeme_musculaire" % z, "scanner/%s/coronal" % z, "parties_molles", lat=True, var=1, fen="parenchyme")
    K("irm_%s_fracture" % z, "irm/%s/coronal" % z, "diaphyse", lat=True, var=2)
    K("irm_%s_luxation" % z, "irm/%s/coronal" % z, "articulation", lat=True, var=2)
    K("irm_%s_ligament" % z, "irm/%s/coronal" % z, "articulation", lat=True, var=2)
    K("irm_%s_nerf" % z, "irm/%s/coronal" % z, "nerf", lat=True)
    K("irm_%s_oedeme_musculaire" % z, "irm/%s/coronal" % z, "muscles", lat=True, var=2)
    K("us_%s_hematome" % z, "echo/%s/membre" % z, "parties_molles", var=2)
    K("us_%s_hematome_pulsatile" % z, "echo/%s/membre" % z, "parties_molles", anim="doppler_turbulent")
    K("us_%s_corticale" % z, "echo/%s/membre" % z, "corticale")
    K("us_%s_ligament" % z, "echo/%s/membre" % z, "ligament")
    K("us_%s_nerf" % z, "echo/%s/membre" % z, "nerf")
    K("us_%s_corps_etranger" % z, "echo/%s/membre" % z, "parties_molles", var=2)
    K("us_%s_oedeme" % z, "echo/%s/membre" % z, "parties_molles")
K("rx_jambe_fracture_femur", "radio/jambe/face", "femur", lat=True, var=2)
K("ct_jambe_fracture_femur", "scanner/jambe/coronal", "femur", lat=True, var=2, fen="os")
K("ct_jambe_hematome_cuisse", "scanner/jambe/coronal", "femur", lat=True, fen="parenchyme")
# --- Tête ---
K("ct_tete_contusions", "scanner/tete/axial_haut", "parenchyme_hemi", lat=True, var=3, mode="add", fen="parenchyme")
K("ct_tete_oedeme", "scanner/tete/axial_haut", "cerveau", fen="parenchyme")
K("ct_tete_fracture", "scanner/tete/axial_haut", "voute_hemi", lat=True, var=3, fen="os")
K("ct_tete_embarrure", "scanner/tete/axial_haut", "voute_hemi", lat=True, var=2, fen="os")
K("ct_tete_pneumencephalie", "scanner/tete/axial_haut", "parenchyme_hemi", lat=True, mode="mul")
K("ct_tete_trajet_projectile", "scanner/tete/axial_haut", "cerveau", var=3, mode="add")
K("ct_tete_hed", "scanner/tete/axial_haut", "voute_hemi", lat=True, var=2, mode="add", fen="parenchyme")
K("ct_tete_hsd", "scanner/tete/axial_haut", "voute_hemi", lat=True, var=2, mode="add", fen="parenchyme")
K("ct_tete_deviation", "scanner/tete/axial_haut", "ligne_mediane", lat=True, fen="parenchyme")
K("ct_tete_citernes", "scanner/tete/axial_base", "citernes", fen="parenchyme")
K("ct_tete_fracture_face", "scanner/tete/axial_base", "face", lat=True, var=3, fen="os")
K("ct_tete_parties_molles_face", "scanner/tete/axial_base", "face", lat=True, var=2)
K("ct_tete_globe", "scanner/tete/axial_base", "orbite", lat=True)
K("ct_tete_rocher", "scanner/tete/axial_base", "rocher", lat=True, fen="os")
K("ct_tete_air_vasculaire", "scanner/tete/axial_haut", "cerveau", mode="mul")
K("rx_tete_fracture", "radio/tete/face", "voute", lat=True, var=2)
K("rx_tete_fracture_face", "radio/tete/face", "face", lat=True, var=2)
K("irm_tete_lesions_axonales", "irm/tete/axial", "cerveau", var=2)
K("irm_tete_contusions", "irm/tete/axial", "cerveau", var=2)
K("irm_tete_hematome", "irm/tete/axial", "voute_hemi", lat=True, var=2)
K("irm_tete_ciel_etoile", "irm/tete/axial", "cerveau")
K("us_tete_onsd", "echo/tete/onsd", "gaine")
K("us_tete_globe", "echo/tete/onsd", "globe", var=2)
# --- Cou ---
K("ct_cou_extravasation", "scanner/cou/sagittal", "vaisseaux", mode="add", fen="parenchyme")
K("ct_cou_hematome", "scanner/cou/sagittal", "parties_molles", var=2)
K("ct_cou_plaie_trachee", "scanner/cou/sagittal", "larynx", fen="poumon")
K("ct_cou_fracture_larynx", "scanner/cou/sagittal", "larynx", fen="os")
K("ct_cou_oedeme_va", "scanner/cou/sagittal", "larynx")
K("ct_cou_fracture_rachis", "scanner/cou/sagittal", "rachis", var=3, fen="os")
K("ct_cou_emphyseme", "scanner/cou/sagittal", "parties_molles", mode="mul", fen="poumon")
K("rx_cou_fracture_rachis", "radio/cou/profil", "rachis", var=3)
K("irm_cou_moelle", "irm/cou/sagittal", "moelle", var=2)
K("irm_cou_moelle_etendue", "irm/cou/sagittal", "moelle")
K("irm_cou_ligaments", "irm/cou/sagittal", "ligaments")
K("us_cou_hematome", "echo/cou/cou", "vaisseaux", anim="doppler_turbulent")
# --- Thorax ---
K("rx_thorax_fracture_cotes", "radio/thorax/face", "cotes", lat=True, var=3)
K("rx_thorax_volet", "radio/thorax/face", "cotes", lat=True, var=2)
K("rx_thorax_contusion", "radio/thorax/face", "hemithorax", lat=True, var=2)
K("rx_thorax_pneumothorax", "radio/thorax/face", "apex", lat=True, var=2, mode="mul")
K("rx_thorax_pneumothorax_compressif", "radio/thorax/face", "hemithorax", lat=True, mode="mul")
K("rx_thorax_deviation_mediastin", "radio/thorax/face", "mediastin", lat=True)
K("rx_thorax_hemothorax", "radio/thorax/face", "base", lat=True, var=2)
K("rx_thorax_hemothorax_massif", "radio/thorax/face", "hemithorax", lat=True)
K("rx_thorax_mediastin_large", "radio/thorax/face", "mediastin")
K("rx_thorax_silhouette", "radio/thorax/face", "coeur")
K("rx_thorax_opacites_bilaterales", "radio/thorax/face", "poumons", var=2)
K("rx_thorax_encombrement", "radio/thorax/face", "poumons")
K("ct_thorax_fracture_cotes", "scanner/thorax/axial_bas", "cotes", lat=True, var=3, fen="os")
K("ct_thorax_contusion", "scanner/thorax/axial_bas", "poumon", lat=True, var=2, fen="poumon")
K("ct_thorax_pneumothorax", "scanner/thorax/axial_haut", "plevre_ant", lat=True, var=2, mode="mul", fen="poumon")
K("ct_thorax_pneumothorax_compressif", "scanner/thorax/axial_haut", "poumon", lat=True, mode="mul", fen="poumon")
K("ct_thorax_hemothorax", "scanner/thorax/axial_bas", "plevre_post", lat=True, var=2, fen="parenchyme")
K("ct_thorax_hemopericarde", "scanner/thorax/axial_bas", "pericarde", fen="parenchyme")
K("ct_thorax_rupture_aorte", "scanner/thorax/axial_haut", "aorte", fen="parenchyme")
K("ct_thorax_hematome_mediastin", "scanner/thorax/axial_haut", "mediastin", fen="parenchyme")
K("ct_thorax_verre_depoli", "scanner/thorax/axial_bas", "poumons", var=2, fen="poumon")
K("ct_thorax_air_vasculaire", "scanner/thorax/axial_bas", "coeur", mode="mul")
K("ct_thorax_fracture_vertebre", "scanner/thorax/axial_haut", "rachis", var=2, fen="os")
K("rx_thorax_fracture_vertebre", "radio/thorax/face", "mediastin", var=2)
K("us_thorax_pneumothorax", "echo/thorax/pleural", "ligne_pleurale", anim="glissement_absent")
K("us_thorax_hemothorax", "echo/thorax/pleural", "cul_de_sac", var=2)
K("us_thorax_lignes_b", "echo/thorax/pleural", "sous_pleural", var=2)
K("us_thorax_fracture_cote", "echo/thorax/pleural", "cote")
K("us_thorax_epanchement_pericarde", "echo/thorax/pericarde", "pericarde", var=2)
K("us_thorax_tamponnade", "echo/thorax/pericarde", "pericarde", anim="collapsus_vd")
K("us_thorax_hypokinesie", "echo/thorax/pericarde", "coeur", anim="hypokinesie")
K("us_thorax_bulles", "echo/thorax/pericarde", "cavites_droites", anim="bulles")
K("us_thorax_fibrillation", "echo/thorax/pericarde", "coeur", anim="fibrillation")
K("us_thorax_aesp", "echo/thorax/pericarde", "coeur", anim="contraction_faible")
K("us_thorax_immobile", "echo/thorax/pericarde", "coeur", anim="immobile")
# --- Abdomen ---
K("ct_abdomen_laceration_foie", "scanner/abdomen/axial_haut", "foie", var=3, fen="parenchyme")
K("ct_abdomen_laceration_rate", "scanner/abdomen/axial_haut", "rate", var=3, fen="parenchyme")
K("ct_abdomen_blush_foie", "scanner/abdomen/axial_haut", "foie", mode="add", fen="parenchyme")
K("ct_abdomen_blush_rate", "scanner/abdomen/axial_haut", "rate", mode="add", fen="parenchyme")
K("ct_abdomen_hemoperitoine", "scanner/abdomen/axial_haut", "hemoperitoine", var=2, fen="parenchyme")
K("ct_abdomen_pneumoperitoine", "scanner/abdomen/axial_haut", "air_libre", mode="mul", fen="poumon")
K("ct_abdomen_lesion_rein", "scanner/abdomen/axial_bas", "rein", lat=True, var=2, fen="parenchyme")
K("ct_abdomen_hematome_retroperitoneal", "scanner/abdomen/axial_bas", "retroperitoine", var=2, fen="parenchyme")
K("ct_abdomen_extravasation_aorte", "scanner/abdomen/axial_haut", "aorte", mode="add", fen="parenchyme")
K("ct_abdomen_infiltration", "scanner/abdomen/axial_bas", "anses", var=2, fen="parenchyme")
K("ct_abdomen_evisceration", "scanner/abdomen/axial_bas", "parties_molles", var=2)
K("ct_abdomen_fracture_vertebre", "scanner/abdomen/axial_bas", "rachis", var=2, fen="os")
K("rx_abdomen_pneumoperitoine", "radio/abdomen/face", "coupoles", var=2, mode="mul")
K("rx_abdomen_fracture_vertebre", "radio/abdomen/face", "rachis", var=2)
K("us_abdomen_morison", "echo/abdomen/morison", "espace", var=2)
K("us_abdomen_splenorenal", "echo/abdomen/splenorenal", "espace", var=2)
K("us_abdomen_douglas", "echo/abdomen/pelvien", "douglas", var=2)
K("us_abdomen_perirenal", "echo/abdomen/morison", "rein")
K("us_abdomen_retroperitoine", "echo/abdomen/morison", "retro")
K("irm_thorax_moelle", "irm/thorax/sagittal", "moelle", var=2)
K("irm_abdomen_moelle", "irm/abdomen/sagittal", "moelle", var=2)
K("irm_thorax_moelle_etendue", "irm/thorax/sagittal", "moelle")
K("irm_abdomen_moelle_etendue", "irm/abdomen/sagittal", "moelle")
# --- Bassin ---
K("rx_bassin_fracture_branches", "radio/bassin/face", "branches", lat=True, var=2)
K("rx_bassin_open_book", "radio/bassin/face", "cadre")
K("rx_bassin_open_book_reduit", "radio/bassin/face", "cadre")
K("ct_bassin_fracture", "scanner/bassin/axial", "cadre", lat=True, var=2, fen="os")
K("ct_bassin_disjonction", "scanner/bassin/axial", "cadre", fen="os")
K("ct_bassin_hematome", "scanner/bassin/axial", "hematome_pelvien", var=2, fen="parenchyme")
K("ct_bassin_blush", "scanner/bassin/axial", "vaisseaux_iliaques", lat=True, mode="add", fen="parenchyme")
K("ct_bassin_vessie", "scanner/bassin/axial", "vessie", var=2, fen="parenchyme")
K("us_bassin_douglas", "echo/bassin/pelvien", "douglas", var=2)
# --- Dispositifs (soins visibles) ---
K("rx_thorax_drain", "radio/thorax/face", "hemithorax", lat=True)
K("rx_thorax_cathlon", "radio/thorax/face", "apex", lat=True)
K("rx_thorax_sonde_iot", "radio/thorax/face", "trachee")
K("ct_thorax_drain", "scanner/thorax/axial_bas", "plevre_post", lat=True, mode="add")
K("rx_cou_collier", "radio/cou/profil", "parties_molles")
K("rx_cou_canule", "radio/cou/profil", "larynx")
K("rx_bassin_ceinture", "radio/bassin/face", "parties_molles")
for z in MEMBRES:
    K("rx_%s_attelle" % z, "radio/%s/face" % z, "parties_molles", lat=True)
    K("rx_%s_garrot" % z, "radio/%s/face" % z, "parties_molles", lat=True)
K("rx_jambe_attelle_traction", "radio/jambe/face", "parties_molles", lat=True)
K("rx_jambe_aiguille_io", "radio/jambe/face", "articulation", lat=True)

# Dispositifs : traitement appliqué sur la blessure (ou sur le patient) -> calques ajoutés
DISPOSITIFS = {
 "drainage_thoracique": ["rx_thorax_drain","ct_thorax_drain"],
 "exsufflation_aiguille": ["rx_thorax_cathlon"],
 "thoracostomie_doigt": [],
 "iot": ["rx_thorax_sonde_iot"],
 "collier_cervical": ["rx_cou_collier"],
 "cricothyroidotomie": ["rx_cou_canule"],
 "ceinture_pelvienne": ["rx_bassin_ceinture"],
 "attelle": ["rx_{z}_attelle"],
 "garrot": ["rx_{z}_garrot"],
 "attelle_traction": ["rx_jambe_attelle_traction"],
 "vio": ["rx_jambe_aiguille_io"],
}
# Un dispositif peut changer la variante d'un signe (ex. ceinture pelvienne : diastasis réduit sur la radio)
SUBSTITUTIONS = {"ceinture_pelvienne": {"rx_bassin_open_book": "rx_bassin_open_book_reduit"}}

# Règles liées au mécanisme de l'instance (projectile resté en place)
MECANISME = {
 "BALLE": dict(radio=[dict(calque="rx_{z}_projectile", cr="Corps étranger métallique (projectile) en place", sens=0.7, tag="metal")],
               scanner=[dict(calque="ct_{z}_projectile", cr="Projectile métallique en place, artefacts en étoile", sens=0.7, tag="metal")]),
}
# tag "metal" : si le projectile est présent (tirage de sens) -> IRM refusée. Le tirage est mémorisé par instance.

# -------------------------------------------------------------------------------------------
# Signes d'imagerie par blessure
#   S(calque, cr, sens=1.0, seuil_ml=None, ref_ml=None, apres_s=None, zone=None, cote=None, tag=None)
#   sens     : probabilité de voir le signe (tirée une fois par instance et par examen, puis mémorisée)
#   seuil_ml : volume interne perdu (cumul de saignement_interne de l'instance) en dessous duquel rien n'est visible
#   ref_ml   : volume pour une opacité pleine (alpha = clamp(perte/ref_ml, ml_alpha_min, 1))
#   apres_s  : le signe n'apparaît qu'après ce temps depuis la blessure (ex. contusion pulmonaire en radio)
#   zone     : zone imposée (blessures "global" ou complications d'organe) ; cote : "D"/"G" imposé, "hasard" = tiré une fois
# Une blessure sans signe pour un examen = examen normal pour elle. "note" = ce que le joueur doit comprendre.
# -------------------------------------------------------------------------------------------
def S(calque, cr, sens=1.0, **kw):
    d = dict(calque=calque, cr=cr, sens=sens); d.update({k: v for k, v in kw.items() if v is not None}); return d

IMG = {}
def B(id, note="", **exams):
    IMG[id] = dict(note=note, **{e: (v if isinstance(v, list) else [v]) for e, v in exams.items()})

# ---------- Blessures communes ----------
B("plaie_superficielle", "Diagnostic clinique ; imagerie inutile.",
  scanner=S("ct_{z}_hematome_sc", "Infiltration discrète des parties molles superficielles", 0.6))
B("contusion", "Hématome des parties molles, sans lésion profonde.",
  scanner=S("ct_{z}_hematome_sc", "Hématome des parties molles", 0.9),
  echo=S("us_{z}_hematome", "Collection hypoéchogène sous-cutanée", 0.8),
  irm=S("irm_{z}_oedeme_musculaire", "Œdème et hématome musculaire", 1.0))
B("plaie_profonde", "Trajet visible au scanner ; la radio cherche surtout un corps étranger.",
  radio=S("rx_{z}_emphyseme", "Bulles d'air dans les parties molles le long du trajet", 0.6),
  scanner=S("ct_{z}_trajet", "Trajet lésionnel des parties molles avec air et hématome", 1.0),
  echo=S("us_{z}_hematome", "Hématome le long du trajet", 0.7))
B("hemorragie_arterielle", "Saignement extériorisé : l'imagerie ne doit pas retarder le garrot.",
  scanner=S("ct_{z}_extravasation", "Fuite active de produit de contraste artériel (blush)", 1.0),
  echo=S("us_{z}_hematome_pulsatile", "Hématome avec flux turbulent au Doppler", 0.8))
B("hemorragie_veineuse", "",
  scanner=S("ct_{z}_hematome_profond", "Volumineux hématome intramusculaire, pas de fuite artérielle", 1.0),
  echo=S("us_{z}_hematome", "Hématome profond hypoéchogène", 0.8))
B("lesion_vasculaire_jonctionnelle", "Scanner seulement si le saignement est contrôlé.",
  scanner=[S("ct_bassin_blush", "Fuite de contraste de l'axe iliaque ou fémoral commun", 1.0),
           S("ct_bassin_hematome", "Hématome de la racine de cuisse", 1.0, ref_ml=800)],
  echo=S("us_bassin_douglas", "Hématome de la racine de cuisse, sans épanchement intra-abdominal", 0.4))
B("fracture_fermee", "",
  radio=S("rx_{z}_fracture", "Fracture diaphysaire déplacée", 0.95),
  scanner=S("ct_{z}_fracture", "Fracture diaphysaire, fragments déplacés", 1.0),
  irm=S("irm_{z}_fracture", "Trait de fracture et œdème osseux", 0.9),
  echo=S("us_{z}_corticale", "Rupture de la corticale osseuse (échographie osseuse)", 0.5))
B("fracture_ouverte", "",
  radio=[S("rx_{z}_fracture", "Fracture déplacée", 0.95), S("rx_{z}_emphyseme", "Air dans les parties molles en regard du foyer", 0.8)],
  scanner=[S("ct_{z}_fracture", "Fracture ouverte : foyer communiquant avec la peau, bulles d'air", 1.0)],
  echo=S("us_{z}_corticale", "Rupture de la corticale osseuse", 0.5))
B("fracture_femur", "Saignement interne de la cuisse visible au scanner.",
  radio=S("rx_jambe_fracture_femur", "Fracture diaphysaire du fémur, chevauchement des fragments", 1.0),
  scanner=[S("ct_jambe_fracture_femur", "Fracture diaphysaire du fémur", 1.0),
           S("ct_jambe_hematome_cuisse", "Hématome de cuisse", 1.0, seuil_ml=200, ref_ml=1500)],
  irm=S("irm_jambe_fracture", "Fracture du fémur", 1.0),
  echo=S("us_jambe_corticale", "Rupture de la corticale fémorale", 0.6))
B("luxation", "",
  radio=S("rx_{z}_luxation", "Perte de congruence articulaire (luxation)", 1.0),
  scanner=S("ct_{z}_luxation", "Luxation, pas de fracture associée", 1.0),
  irm=S("irm_{z}_luxation", "Luxation avec lésions capsulo-ligamentaires", 1.0))
B("entorse", "Radio normale : elle sert à éliminer une fracture.",
  irm=S("irm_{z}_ligament", "Rupture partielle ligamentaire et œdème", 0.95),
  echo=S("us_{z}_ligament", "Ligament épaissi et hypoéchogène", 0.6))
B("lesion_nerveuse", "Diagnostic surtout clinique (déficit).",
  irm=S("irm_{z}_nerf", "Discontinuité du nerf", 0.7),
  echo=S("us_{z}_nerf", "Interruption du nerf à l'échographie", 0.5))
B("ecrasement_membre", "L'imagerie montre l'œdème musculaire ; le danger est biologique (potassium).",
  scanner=S("ct_{z}_oedeme_musculaire", "Infiltration et œdème musculaire diffus", 0.8),
  irm=S("irm_{z}_oedeme_musculaire", "Œdème musculaire étendu, nécrose débutante", 1.0),
  echo=S("us_{z}_oedeme", "Muscles épaissis, perte de l'architecture fibrillaire", 0.6))
B("delabrement_membre", "",
  radio=[S("rx_{z}_fracture_comminutive", "Fracture comminutive multifragmentaire", 1.0), S("rx_{z}_emphyseme", "Air diffus dans les parties molles", 1.0)],
  scanner=[S("ct_{z}_fracture_comminutive", "Fracas osseux, perte de substance des parties molles", 1.0), S("ct_{z}_extravasation", "Fuite active de contraste", 0.6)])
B("amputation", "",
  radio=S("rx_{z}_amputation", "Section osseuse, moignon", 1.0),
  scanner=S("ct_{z}_amputation", "Moignon d'amputation", 1.0))
B("plaie_eclat", "IRM contre-indiquée (métal).",
  radio=S("rx_{z}_eclats", "Multiples corps étrangers métalliques radio-opaques", 1.0, tag="metal"),
  scanner=S("ct_{z}_eclats", "Multiples fragments métalliques avec artefacts", 1.0, tag="metal"),
  echo=S("us_{z}_corps_etranger", "Corps étrangers hyperéchogènes avec cône d'ombre", 0.6))
# ---------- Tête ----------
B("plaie_cuir_chevelu", "", scanner=S("ct_tete_hematome_sc", "Hématome épicrânien, pas de lésion intracrânienne", 1.0))
B("tc_leger", "Le scanner est normal : c'est le résultat attendu. Il sert à éliminer un hématome.",
  irm=S("irm_tete_lesions_axonales", "Quelques microsaignements punctiformes", 0.2))
B("tc_grave", "",
  scanner=[S("ct_tete_contusions", "Contusions hémorragiques cortico-sous-corticales", 1.0), S("ct_tete_oedeme", "Œdème cérébral diffus, sillons effacés", 0.8)],
  irm=[S("irm_tete_lesions_axonales", "Lésions axonales diffuses", 1.0), S("irm_tete_contusions", "Contusions cérébrales multiples", 1.0)],
  echo=S("us_tete_onsd", "Gaine du nerf optique élargie (supérieure à 5 mm) : hypertension intracrânienne probable", 0.8))
B("fracture_crane", "",
  radio=S("rx_tete_fracture", "Trait de fracture de la voûte", 0.7),
  scanner=[S("ct_tete_fracture", "Fracture de la voûte crânienne (fenêtre osseuse)", 1.0), S("ct_tete_pneumencephalie", "Bulles d'air intracrâniennes", 0.3)])
B("lesion_cerebrale_majeure", "IRM contre-indiquée (projectile).",
  radio=S("rx_tete_projectile", "Projectile ou fragments métalliques intracrâniens", 1.0, tag="metal"),
  scanner=[S("ct_tete_trajet_projectile", "Trajet intracérébral, hémorragie et fragments osseux", 1.0, tag="metal"), S("ct_tete_oedeme", "Œdème cérébral", 1.0)])
B("trauma_facial", "",
  radio=S("rx_tete_fracture_face", "Fracture du massif facial ou de la mandibule", 0.6),
  scanner=S("ct_tete_fracture_face", "Fractures du massif facial", 1.0))
B("plaie_face", "", scanner=S("ct_tete_parties_molles_face", "Plaie et infiltration des parties molles de la face", 0.8))
B("trauma_oculaire", "Pas d'échographie appuyée sur un globe ouvert.",
  scanner=S("ct_tete_globe", "Globe oculaire déformé, hémorragie intra-oculaire", 0.8),
  echo=S("us_tete_globe", "Hémorragie du vitré ou décollement de rétine", 0.8))
B("rupture_tympan", "Diagnostic à l'otoscope.",
  scanner=S("ct_tete_rocher", "Comblement de l'oreille moyenne", 0.5, zone="tete"))
B("brulure_va", "Diagnostic à la fibroscopie ; l'imagerie est peu utile au début.",
  scanner=S("ct_cou_oedeme_va", "Épaississement des parties molles laryngées", 0.4, zone="cou"))
B("inhalation_fumees", "Imagerie normale : diagnostic clinique et biologique (CO, lactates).")
# ---------- Cou ----------
B("plaie_vasculaire_cou", "",
  scanner=[S("ct_cou_extravasation", "Fuite de contraste carotidienne ou jugulaire", 1.0), S("ct_cou_hematome", "Hématome cervical compressif", 1.0)],
  echo=S("us_cou_hematome", "Hématome cervical avec flux turbulent au Doppler", 0.85))
B("plaie_trachee", "",
  radio=S("rx_cou_emphyseme", "Emphysème sous-cutané cervical et pneumomédiastin", 0.8),
  scanner=[S("ct_cou_plaie_trachee", "Brèche de la paroi trachéale", 0.9), S("ct_cou_emphyseme", "Emphysème cervical", 1.0)])
B("fracture_larynx", "",
  radio=S("rx_cou_emphyseme", "Emphysème des parties molles du cou", 0.6),
  scanner=[S("ct_cou_fracture_larynx", "Fracture du cartilage thyroïde ou cricoïde", 1.0), S("ct_cou_emphyseme", "Emphysème cervical", 0.8)])
B("rachis_cervical", "Une lésion de moelle sans fracture peut avoir un scanner normal : l'IRM tranche.",
  radio=S("rx_cou_fracture_rachis", "Fracture-luxation d'une vertèbre cervicale (profil)", 0.7),
  scanner=S("ct_cou_fracture_rachis", "Fracture vertébrale cervicale avec recul du mur postérieur", 0.85),
  irm=[S("irm_cou_moelle", "Contusion médullaire, hypersignal T2", 1.0), S("irm_cou_ligaments", "Rupture ligamentaire postérieure", 0.8)])
# ---------- Thorax ----------
B("fracture_cotes", "",
  radio=S("rx_thorax_fracture_cotes", "Fractures costales", 0.75),
  scanner=S("ct_thorax_fracture_cotes", "Fractures costales", 1.0),
  echo=S("us_thorax_fracture_cote", "Rupture de la corticale costale", 0.6))
B("volet_costal", "",
  radio=S("rx_thorax_volet", "Fractures étagées de plusieurs côtes, double trait", 0.9),
  scanner=[S("ct_thorax_fracture_cotes", "Volet costal : au moins 3 côtes fracturées en 2 endroits", 1.0), S("ct_thorax_contusion", "Contusion pulmonaire sous-jacente", 0.8)])
B("contusion_pulmonaire", "En radio, elle n'apparaît souvent qu'après plusieurs minutes de jeu.",
  radio=S("rx_thorax_contusion", "Opacité alvéolaire mal limitée", 0.7, apres_s=300),
  scanner=S("ct_thorax_contusion", "Plage de condensation et de verre dépoli", 1.0),
  echo=S("us_thorax_lignes_b", "Lignes B multiples, condensation sous-pleurale", 0.7))
B("pneumothorax_simple", "En radio couchée, la moitié des pneumothorax passent inaperçus.",
  radio=S("rx_thorax_pneumothorax", "Hyperclarté de l'apex sans trame, ligne pleurale visible", 0.5),
  scanner=S("ct_thorax_pneumothorax", "Pneumothorax antérieur", 1.0),
  echo=S("us_thorax_pneumothorax", "Absence de glissement pleural, point poumon", 0.9))
B("pneumothorax_ouvert", "",
  radio=[S("rx_thorax_pneumothorax", "Pneumothorax", 0.8), S("rx_thorax_emphyseme", "Emphysème sous-cutané", 0.7)],
  scanner=[S("ct_thorax_pneumothorax", "Pneumothorax", 1.0), S("ct_thorax_trajet", "Plaie pariétale transfixiante", 1.0)],
  echo=S("us_thorax_pneumothorax", "Absence de glissement pleural", 0.9))
B("hemothorax", "Visible en radio à partir de 300 ml environ ; l'échographie le voit plus tôt.",
  radio=S("rx_thorax_hemothorax", "Opacité de la base, cul-de-sac émoussé", 0.9, seuil_ml=300, ref_ml=1200),
  scanner=S("ct_thorax_hemothorax", "Épanchement pleural de densité sanguine", 1.0, seuil_ml=20, ref_ml=1200),
  echo=S("us_thorax_hemothorax", "Épanchement pleural au-dessus de la coupole", 0.9, seuil_ml=50, ref_ml=1000))
B("plaie_cardiaque", "",
  scanner=S("ct_thorax_hemopericarde", "Hémopéricarde", 1.0, seuil_ml=30, ref_ml=300),
  echo=S("us_thorax_epanchement_pericarde", "Épanchement péricardique", 0.95, seuil_ml=30, ref_ml=300))
B("contusion_myocardique", "Diagnostic à l'ECG et à la troponine.",
  echo=S("us_thorax_hypokinesie", "Zone du ventricule droit qui se contracte mal", 0.5))
B("commotio_cordis", "Aucun signe d'imagerie ; le cœur est structurellement normal.")
B("asphyxie_traumatique", "Diagnostic clinique (pétéchies, cyanose cervico-faciale).",
  scanner=S("ct_thorax_contusion", "Discrètes contusions pulmonaires", 0.3))
B("poumon_blast", "",
  radio=S("rx_thorax_opacites_bilaterales", "Opacités bilatérales en ailes de papillon", 0.8, apres_s=120, zone="thorax"),
  scanner=S("ct_thorax_verre_depoli", "Verre dépoli et condensations bilatérales", 1.0, zone="thorax"),
  echo=S("us_thorax_lignes_b", "Lignes B bilatérales", 0.8, zone="thorax"))
B("rupture_aortique", "",
  radio=S("rx_thorax_mediastin_large", "Médiastin élargi, bouton aortique effacé", 0.85),
  scanner=[S("ct_thorax_rupture_aorte", "Faux anévrisme de l'isthme aortique", 1.0), S("ct_thorax_hematome_mediastin", "Hématome médiastinal", 1.0)])
# ---------- Abdomen / bassin / rachis ----------
B("contusion_abdominale", "Un scanner normal n'exclut pas une rupture retardée.",
  scanner=S("ct_abdomen_infiltration", "Infiltration de la graisse mésentérique", 0.5))
B("plaie_abdominale", "",
  scanner=[S("ct_abdomen_trajet", "Trajet pariétal pénétrant le péritoine", 1.0), S("ct_abdomen_pneumoperitoine", "Air libre intrapéritonéal", 0.6), S("ct_abdomen_hemoperitoine", "Épanchement intrapéritonéal", 1.0, seuil_ml=50, ref_ml=1500)],
  echo=S("us_abdomen_morison", "Épanchement anéchogène de l'espace de Morison", 0.85, seuil_ml=200, ref_ml=1500))
B("evisceration", "Diagnostic évident à l'œil.", scanner=S("ct_abdomen_evisceration", "Anses extériorisées à travers la paroi", 1.0))
B("lesion_foie", "",
  scanner=[S("ct_abdomen_laceration_foie", "Lacération hépatique", 1.0), S("ct_abdomen_blush_foie", "Fuite active de contraste hépatique", 0.6), S("ct_abdomen_hemoperitoine", "Hémopéritoine", 1.0, seuil_ml=50, ref_ml=1500)],
  echo=S("us_abdomen_morison", "Épanchement anéchogène de l'espace de Morison", 0.85, seuil_ml=200, ref_ml=1500))
B("lesion_rate", "",
  scanner=[S("ct_abdomen_laceration_rate", "Fracture splénique", 1.0), S("ct_abdomen_blush_rate", "Fuite active de contraste splénique", 0.6), S("ct_abdomen_hemoperitoine", "Hémopéritoine", 1.0, seuil_ml=50, ref_ml=1500)],
  echo=S("us_abdomen_splenorenal", "Épanchement de l'espace spléno-rénal", 0.85, seuil_ml=200, ref_ml=1500))
B("lesion_rein", "Le rein est rétropéritonéal : l'eFAST est souvent normal.",
  scanner=S("ct_abdomen_lesion_rein", "Fracture rénale avec hématome périrénal", 1.0, cote="hasard"),
  echo=S("us_abdomen_perirenal", "Hématome périrénal", 0.4))
B("perforation_digestive", "",
  radio=S("rx_abdomen_pneumoperitoine", "Croissant gazeux sous les coupoles (pneumopéritoine)", 0.6),
  scanner=S("ct_abdomen_pneumoperitoine", "Air libre extradigestif", 0.95),
  echo=S("us_abdomen_douglas", "Lame liquidienne peu abondante", 0.3))
B("hemorragie_gros_vaisseaux", "Patient presque toujours trop instable pour le scanner.",
  scanner=[S("ct_abdomen_hematome_retroperitoneal", "Hématome rétropéritonéal massif", 1.0), S("ct_abdomen_extravasation_aorte", "Fuite de contraste aortique ou cave", 1.0)],
  echo=[S("us_abdomen_morison", "Épanchement intra-abdominal abondant", 0.7, seuil_ml=300, ref_ml=2000), S("us_abdomen_retroperitoine", "Hématome rétropéritonéal autour de l'aorte", 0.5)])
B("fracture_bassin_stable", "",
  radio=S("rx_bassin_fracture_branches", "Fracture des branches ilio- et ischio-pubiennes", 0.9),
  scanner=S("ct_bassin_fracture", "Fracture du cadre obturateur, anneau pelvien stable", 1.0))
B("fracture_bassin_instable", "La ceinture pelvienne réduit l'écart et peut masquer la disjonction sur la radio.",
  radio=S("rx_bassin_open_book", "Disjonction de la symphyse pubienne et des sacro-iliaques (open book)", 1.0),
  scanner=[S("ct_bassin_disjonction", "Disjonction pubienne et sacro-iliaque", 1.0), S("ct_bassin_hematome", "Hématome pelvien", 1.0, seuil_ml=100, ref_ml=2000), S("ct_bassin_blush", "Fuite active de contraste pelvienne", 0.6)],
  echo=S("us_bassin_douglas", "Épanchement pelvien", 0.5, seuil_ml=300, ref_ml=2000))
B("lesion_vessie", "",
  scanner=S("ct_bassin_vessie", "Fuite de contraste vésicale au temps tardif", 0.9),
  echo=S("us_bassin_douglas", "Épanchement pelvien", 0.5))
B("rachis_dorsolombaire", "",
  radio=S("rx_{z}_fracture_vertebre", "Tassement ou fracture vertébrale", 0.7),
  scanner=S("ct_{z}_fracture_vertebre", "Fracture vertébrale avec recul du mur postérieur", 1.0),
  irm=S("irm_{z}_moelle", "Compression médullaire, hypersignal T2", 1.0))
# ---------- Brûlures et agents physiques ----------
B("brulure_1", "Diagnostic clinique.")
B("brulure_2s", "Diagnostic clinique.")
B("brulure_2p", "Diagnostic clinique.")
B("brulure_3", "Diagnostic clinique.")
B("brulure_chimique", "Diagnostic clinique.")
B("brulure_oculaire_chimique", "Diagnostic clinique (pH des larmes).")
B("brulure_electrique", "Les lésions profondes sont sous-estimées à la peau ; l'IRM les montre.",
  irm=S("irm_jambe_oedeme_musculaire", "Nécrose musculaire profonde le long du trajet électrique", 0.8, zone="jambe", cote="hasard"),
  scanner=S("ct_jambe_oedeme_musculaire", "Hypodensités musculaires profondes", 0.4, zone="jambe", cote="hasard"))
B("electrisation", "Imagerie normale : diagnostic à l'ECG.")
B("envenimation", "", echo=S("us_jambe_oedeme", "Œdème sous-cutané local", 0.6, zone="jambe", cote="hasard"))
B("syndrome_cholinergique", "", radio=S("rx_thorax_encombrement", "Encombrement bronchique bilatéral", 0.5, zone="thorax"))
B("irradiation", "Aucun signe d'imagerie en temps de jeu.")
B("noyade", "",
  radio=S("rx_thorax_opacites_bilaterales", "Opacités alvéolaires bilatérales", 0.7, zone="thorax"),
  scanner=S("ct_thorax_verre_depoli", "Verre dépoli bilatéral", 1.0, zone="thorax"),
  echo=S("us_thorax_lignes_b", "Lignes B bilatérales", 0.85, zone="thorax"))
# ---------- Complications (zone = celle de la blessure mère, sauf zone imposée) ----------
B("pneumothorax_compressif", "Diagnostic clinique : l'exsufflation ne doit pas attendre l'image.",
  radio=[S("rx_thorax_pneumothorax_compressif", "Hémithorax hyperclair, coupole abaissée", 1.0, zone="thorax"), S("rx_thorax_deviation_mediastin", "Déviation du médiastin du côté opposé", 1.0, zone="thorax")],
  scanner=S("ct_thorax_pneumothorax_compressif", "Pneumothorax complet compressif", 1.0, zone="thorax"),
  echo=S("us_thorax_pneumothorax", "Absence de glissement pleural sur tout l'hémithorax", 0.95, zone="thorax"))
B("hemothorax_massif", "",
  radio=S("rx_thorax_hemothorax_massif", "Opacité de tout l'hémithorax", 1.0, zone="thorax", ref_ml=1500),
  scanner=S("ct_thorax_hemothorax", "Hémothorax de grande abondance", 1.0, zone="thorax", ref_ml=1200),
  echo=S("us_thorax_hemothorax", "Épanchement pleural massif", 1.0, zone="thorax", ref_ml=1000))
B("tamponnade", "",
  radio=S("rx_thorax_silhouette", "Silhouette cardiaque élargie", 0.2, zone="thorax"),
  scanner=S("ct_thorax_hemopericarde", "Hémopéricarde compressif", 1.0, zone="thorax"),
  echo=S("us_thorax_tamponnade", "Épanchement péricardique avec collapsus diastolique du ventricule droit", 0.95, zone="thorax"))
B("hematome_extradural", "",
  scanner=S("ct_tete_hed", "Lentille biconvexe hyperdense contre la voûte (hématome extradural)", 1.0, zone="tete"),
  irm=S("irm_tete_hematome", "Hématome extradural", 1.0, zone="tete"),
  echo=S("us_tete_onsd", "Gaine du nerf optique élargie", 0.7, zone="tete"))
B("hematome_sous_dural", "",
  scanner=S("ct_tete_hsd", "Croissant hyperdense le long de l'hémisphère (hématome sous-dural aigu)", 1.0, zone="tete"),
  irm=S("irm_tete_hematome", "Hématome sous-dural", 1.0, zone="tete"),
  echo=S("us_tete_onsd", "Gaine du nerf optique élargie", 0.7, zone="tete"))
B("engagement", "",
  scanner=[S("ct_tete_deviation", "Déviation de la ligne médiane", 1.0, zone="tete"), S("ct_tete_citernes", "Citernes de la base effacées", 1.0, zone="tete")],
  echo=S("us_tete_onsd", "Gaine du nerf optique très élargie", 0.9, zone="tete"))
B("convulsions", "Pas de signe propre ; l'imagerie montre la cause éventuelle.")
B("obstruction_va", "Diagnostic clinique.")
B("oedeme_laryngé", "", scanner=S("ct_cou_oedeme_va", "Œdème laryngé obstructif", 0.8, zone="cou"))
B("arret_respiratoire", "Diagnostic clinique.")
B("hypoxie_grave", "Diagnostic clinique et saturation ; l'imagerie montre la cause.")
B("choc_neurogenique", "Diagnostic clinique ; l'imagerie montre la lésion du rachis.")
B("aggravation_medullaire", "",
  irm=S("irm_{z}_moelle_etendue", "Hypersignal médullaire étendu, hématomyélie", 1.0))
B("embolie_gazeuse", "",
  scanner=[S("ct_thorax_air_vasculaire", "Air dans les cavités cardiaques droites", 0.9, zone="thorax"), S("ct_tete_air_vasculaire", "Bulles d'air dans les vaisseaux cérébraux", 0.5, zone="tete")],
  echo=S("us_thorax_bulles", "Bulles hyperéchogènes dans les cavités droites", 0.8, zone="thorax"))
B("embolie_graisseuse", "",
  irm=S("irm_tete_ciel_etoile", "Multiples petits hypersignaux en diffusion (ciel étoilé)", 0.9, zone="tete"),
  scanner=S("ct_thorax_verre_depoli", "Verre dépoli bilatéral", 0.6, zone="thorax"))
B("syndrome_compartimental", "Diagnostic clinique ou par mesure de pression ; ne pas attendre l'imagerie.",
  irm=S("irm_{z}_oedeme_musculaire", "Œdème musculaire d'une loge", 0.6))
B("crush_syndrome", "Diagnostic biologique et ECG.")
B("choc_brule", "Diagnostic clinique.")
B("compartiment_brule", "Diagnostic clinique.")
B("intox_cyanure_grave", "Diagnostic clinique et biologique.")
B("anaphylaxie", "Diagnostic clinique.")
B("detresse_toxique", "", radio=S("rx_thorax_opacites_bilaterales", "Opacités alvéolaires bilatérales", 0.6, zone="thorax"))
B("rhabdomyolyse", "Diagnostic biologique (CPK, urines).")
B("oap_noyade", "",
  radio=S("rx_thorax_opacites_bilaterales", "Œdème pulmonaire : opacités alvéolaires bilatérales", 0.9, zone="thorax"),
  scanner=S("ct_thorax_verre_depoli", "Verre dépoli bilatéral", 1.0, zone="thorax"),
  echo=S("us_thorax_lignes_b", "Lignes B bilatérales confluentes", 0.95, zone="thorax"))
B("hypothermie", "Diagnostic au thermomètre.")
B("hemorragie_interne_retardee", "",
  scanner=[S("ct_abdomen_laceration_rate", "Rupture secondaire d'un hématome splénique", 1.0, zone="abdomen"), S("ct_abdomen_hemoperitoine", "Hémopéritoine", 1.0, zone="abdomen", seuil_ml=50, ref_ml=1500)],
  echo=S("us_abdomen_splenorenal", "Épanchement spléno-rénal", 0.85, zone="abdomen", seuil_ml=200, ref_ml=1500))
B("choc_septique", "Diagnostic clinique ; l'imagerie montre la perforation responsable.")
B("acr_fv", "Échographie cardiaque pendant la réanimation, sans interrompre le massage plus de 10 s.",
  echo=S("us_thorax_fibrillation", "Mouvements désordonnés des parois, pas de contraction efficace", 0.9, zone="thorax"))
B("acr_aesp", "",
  echo=S("us_thorax_aesp", "Contractions faibles sans pouls (pseudo-AESP) ou absence de contraction", 0.9, zone="thorax"))
B("acr_asystolie", "", echo=S("us_thorax_immobile", "Cœur immobile", 1.0, zone="thorax"))

# Comptes rendus des examens normaux, par examen et zone
NORMAL = {
 "radio":   {"tete":"Pas de fracture visible de la voûte ni de la face.","cou":"Alignement vertébral cervical conservé.","thorax":"Poumons bien aérés, pas d'épanchement visible, médiastin de taille normale.","abdomen":"Pas d'air sous les coupoles, rachis lombaire aligné.","bassin":"Anneau pelvien continu, pas de fracture.","bras":"Pas de fracture ni de luxation.","jambe":"Pas de fracture ni de luxation."},
 "scanner": {"tete":"Pas d'hématome, pas d'effet de masse, pas de fracture.","cou":"Rachis cervical sans fracture, axes vasculaires perméables.","thorax":"Pas de pneumothorax, pas d'épanchement, aorte normale.","abdomen":"Pas d'épanchement, organes pleins sans lésion.","bassin":"Anneau pelvien intact, pas d'hématome.","bras":"Os et parties molles sans anomalie.","jambe":"Os et parties molles sans anomalie."},
 "irm":     {"tete":"Parenchyme cérébral normal.","cou":"Moelle cervicale de signal normal, ligaments continus.","thorax":"Moelle dorsale de signal normal.","abdomen":"Cône médullaire et rachis lombaire normaux.","bras":"Os, ligaments et muscles normaux.","jambe":"Os, ligaments et muscles normaux."},
 "echo":    {"tete":"Gaine du nerf optique de diamètre normal.","cou":"Axes vasculaires du cou sans hématome.","thorax":"Glissement pleural présent des deux côtés, pas d'épanchement pleural ni péricardique.","abdomen":"Pas d'épanchement dans Morison, le spléno-rénal ni le Douglas.","bassin":"Pas d'épanchement pelvien.","bras":"Parties molles sans collection.","jambe":"Parties molles sans collection."},
}

def bundle():
    return dict(examens=EXAMENS, regles=REGLES, ancres=ANCRES, calques=CALQUES, dispositifs=DISPOSITIFS,
                substitutions=SUBSTITUTIONS, mecanisme=MECANISME, signes=IMG, normal=NORMAL)
