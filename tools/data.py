# -*- coding: utf-8 -*-
# Source de vérité : traitements, blessures, complications, tables mécanisme x zone.
# Délais en secondes de jeu. Saignements en ml/min. Effets = deltas sur les constantes de base.

TX = {  # id: (nom, niveau, type, note)
 "compression_manuelle": ("Compression manuelle directe", "secouriste", "geste", "Temporaire : le soignant ne peut rien faire d'autre"),
 "pansement_compressif": ("Pansement compressif", "secouriste", "geste", ""),
 "pansement_hemostatique": ("Pansement hémostatique (méchage)", "secouriste", "geste", "Plaies jonctionnelles et cou"),
 "garrot": ("Garrot tourniquet", "secouriste", "geste", "Noter l'heure ; au-delà de 2 h en jeu compressé, risque d'ischémie"),
 "garrot_jonctionnel": ("Garrot jonctionnel", "infirmier", "geste", "Aine et aisselle"),
 "ceinture_pelvienne": ("Ceinture pelvienne", "secouriste", "geste", "Au niveau des grands trochanters"),
 "pansement_3_cotes": ("Pansement 3 côtés / chest seal à valve", "secouriste", "geste", "Un pansement totalement occlusif sans valve peut créer un pneumothorax compressif"),
 "exsufflation_aiguille": ("Exsufflation à l'aiguille", "medecin", "geste", "2e espace intercostal ligne médio-claviculaire ou 4-5e ligne axillaire ; 30 % de récidive"),
 "thoracostomie_doigt": ("Thoracostomie au doigt", "medecin", "geste", "Patient intubé ventilé"),
 "drainage_thoracique": ("Drainage thoracique", "medecin", "geste", "Définitif"),
 "pericardiocentese": ("Péricardiocentèse", "medecin", "geste", "Geste de sauvetage, temporaire"),
 "collier_cervical": ("Collier cervical", "secouriste", "geste", ""),
 "matelas_coquille": ("Matelas immobilisateur à dépression", "secouriste", "geste", ""),
 "attelle": ("Attelle (dépression ou rigide)", "secouriste", "geste", ""),
 "attelle_traction": ("Attelle de traction", "infirmier", "geste", "Fracture du fémur"),
 "refroidissement": ("Refroidissement à l'eau tempérée 15 min", "secouriste", "geste", "Dans les 20 premières minutes ; attention hypothermie si > 20 % SCB"),
 "lavage_abondant": ("Lavage abondant à l'eau 15-20 min", "secouriste", "geste", "Brûlure chimique, projection oculaire"),
 "champ_humide": ("Champ stérile humide (ne pas réintégrer)", "secouriste", "geste", "Éviscération"),
 "couverture_survie": ("Couverture de survie / réchauffement", "secouriste", "geste", ""),
 "lva": ("Libération des voies aériennes", "secouriste", "geste", "Subluxation mandibulaire si trauma"),
 "aspiration": ("Aspiration des mucosités", "secouriste", "geste", ""),
 "canule_guedel": ("Canule oropharyngée", "secouriste", "geste", "Patient inconscient"),
 "pls": ("Position latérale de sécurité", "secouriste", "geste", "Pas si suspicion rachis sans maintien"),
 "o2_mhc": ("Oxygène au masque haute concentration 15 L/min", "secouriste", "geste", ""),
 "bavu": ("Ventilation au BAVU", "secouriste", "geste", "Pression positive : aggrave un pneumothorax"),
 "iot": ("Intubation orotrachéale", "medecin", "geste", "Après induction (kétamine ou étomidate + célocurine)"),
 "cricothyroidotomie": ("Cricothyroïdotomie", "medecin", "geste", "Échec d'intubation, œdème laryngé"),
 "mce": ("Massage cardiaque externe", "secouriste", "geste", "30:2 sans IOT, continu après IOT"),
 "defibrillation": ("Défibrillation (DSA ou manuel)", "secouriste", "geste", "Uniquement FV / TV sans pouls"),
 "vvp": ("Voie veineuse périphérique", "infirmier", "geste", "Prérequis à tout médicament IV"),
 "vio": ("Voie intra-osseuse", "infirmier", "geste", "Si VVP impossible"),
 "remplissage": ("Remplissage cristalloïdes (NaCl 0,9 % / Ringer lactate)", "infirmier", "medicament", "Hypotension permissive : TAS cible 80-90, PAM >= 80 si TC"),
 "transfusion": ("Transfusion (CGR / plasma)", "medecin", "medicament", "Selon configuration : certains SMUR en emportent"),
 "decontamination": ("Déshabillage / décontamination", "secouriste", "geste", ""),
 "bloc": ("Prise en charge hospitalière (bloc / déchocage)", "hopital", "geste", "Résolution définitive à l'arrivée à l'hôpital"),
 "adrenaline": ("Adrénaline", "medecin", "medicament", "ACR : 1 mg IV/IO toutes les 4 min ; anaphylaxie : 0,5 mg IM"),
 "amiodarone": ("Amiodarone", "medecin", "medicament", "FV/TV réfractaire : 300 mg après le 3e choc, 150 mg après le 5e"),
 "atropine": ("Atropine", "medecin", "medicament", "Bradycardie : 0,5 mg ; organophosphorés : 2 mg répétés jusqu'à assèchement bronchique"),
 "pralidoxime": ("Pralidoxime", "medecin", "medicament", "Neurotoxiques, en plus de l'atropine"),
 "acide_tranexamique": ("Acide tranexamique (Exacyl) 1 g IV", "medecin", "medicament", "Dans les 3 h suivant le trauma"),
 "noradrenaline": ("Noradrénaline", "medecin", "medicament", "Choc après remplissage, choc neurogénique"),
 "morphine": ("Morphine (titration 2-3 mg)", "medecin", "medicament", "Dépresseur respiratoire, hypotension ; antidote naloxone"),
 "ketamine": ("Kétamine", "medecin", "medicament", "Analgésie 0,15-0,3 mg/kg ou induction ; respecte l'hémodynamique"),
 "paracetamol": ("Paracétamol 1 g IV", "infirmier", "medicament", "Douleur modérée"),
 "meopa": ("MEOPA", "secouriste", "medicament", "Douleur modérée ; contre-indiqué si pneumothorax ou TC"),
 "midazolam": ("Midazolam", "medecin", "medicament", "Convulsions, sédation"),
 "osmotherapie": ("Osmothérapie (mannitol ou sérum salé hypertonique)", "medecin", "medicament", "Signes d'engagement"),
 "hydroxocobalamine": ("Hydroxocobalamine (Cyanokit) 5 g", "medecin", "medicament", "Intoxication aux fumées avec signes de gravité"),
 "salbutamol": ("Salbutamol aérosol", "infirmier", "medicament", "Bronchospasme"),
 "corticoides": ("Méthylprednisolone", "medecin", "medicament", "Anaphylaxie (2e intention), œdème"),
 "naloxone": ("Naloxone", "medecin", "medicament", "Surdosage morphinique"),
 "calcium": ("Chlorure / gluconate de calcium", "medecin", "medicament", "Hyperkaliémie (crush syndrome)"),
 "bicarbonate": ("Bicarbonate de sodium", "medecin", "medicament", "Hyperkaliémie, crush syndrome"),
 "antibioprophylaxie": ("Antibioprophylaxie (amoxicilline-acide clavulanique)", "medecin", "medicament", "Fracture ouverte, plaie abdominale"),
}

# Blessures (et complications : même structure, kind="complication")
# I(id, nom, gravite 1-5, saignement ext, saignement int, douleur, effets, signes, complications, traitements, flags)
INJ = {}
def I(id, nom, grav, bleed, ibleed, pain, fx, signes, comp, tx, flags=None, kind="blessure", desc=""):
    INJ[id] = dict(id=id, nom=nom, gravite=grav, saignement=bleed, saignement_interne=ibleed, douleur=pain,
                   effets=fx, signes=signes, complications=[dict(id=c[0], chance=c[1], delai=[c[2], c[3]]) for c in comp],
                   traitements=[dict(tx=t[0], effet=t[1]) for t in tx], flags=flags or [], kind=kind, desc=desc)

# ---------- Blessures communes ----------
I("plaie_superficielle","Plaie superficielle",1,5,0,2,{},["Plaie cutanée","Saignement en nappe"],[],[("pansement_compressif","stop_saignement")])
I("contusion","Contusion / hématome",1,0,0,3,{},["Ecchymose","Tuméfaction douloureuse"],[],[("paracetamol","douleur-2")])
I("plaie_profonde","Plaie profonde / transfixiante musculaire",2,30,0,5,{"fc":5},["Orifice d'entrée (et de sortie)","Saignement veineux"],[],[("pansement_compressif","stop_saignement"),("compression_manuelle","saignement*0.2")])
I("hemorragie_arterielle","Hémorragie artérielle de membre",4,250,0,6,{"fc":10},["Saignement pulsatile en jet","Pâleur"],[],[("garrot","stop_saignement"),("pansement_hemostatique","saignement*0.15"),("pansement_compressif","saignement*0.3"),("compression_manuelle","saignement*0.2")],["membre_inutilisable"])
I("hemorragie_veineuse","Hémorragie veineuse de membre",3,80,0,5,{"fc":5},["Saignement continu sombre abondant"],[],[("pansement_compressif","stop_saignement"),("compression_manuelle","saignement*0.2")])
I("lesion_vasculaire_jonctionnelle","Plaie vasculaire jonctionnelle (aine, aisselle)",5,300,0,6,{"fc":15},["Saignement massif à la racine du membre","Garrot de membre impossible"],[],[("garrot_jonctionnel","stop_saignement"),("pansement_hemostatique","saignement*0.2"),("compression_manuelle","saignement*0.3"),("bloc","guerison")])
I("fracture_fermee","Fracture fermée de membre",2,0,10,7,{"fc":8},["Déformation","Impotence fonctionnelle","Douleur exquise"],[("syndrome_compartimental",0.08,480,900)],[("attelle","saignement_interne*0;douleur-3;stabilise")],["boiterie_ou_arme_impossible"])
I("fracture_ouverte","Fracture ouverte de membre",3,40,15,8,{"fc":10},["Os visible ou plaie en regard de la déformation","Impotence"],[("syndrome_compartimental",0.06,480,900)],[("pansement_compressif","stop_saignement"),("attelle","saignement_interne*0;douleur-3;stabilise"),("antibioprophylaxie","note")],["boiterie_ou_arme_impossible"])
I("fracture_femur","Fracture du fémur",3,0,50,8,{"fc":12},["Raccourcissement et rotation externe","Cuisse tuméfiée"],[("embolie_graisseuse",0.04,600,1200)],[("attelle_traction","saignement_interne*0.2;douleur-4;stabilise"),("attelle","saignement_interne*0.5;douleur-2")],["boiterie_ou_arme_impossible"])
I("luxation","Luxation articulaire",2,0,0,7,{},["Déformation articulaire","Blocage"],[],[("attelle","douleur-3"),("bloc","guerison")],["boiterie_ou_arme_impossible"])
I("entorse","Entorse",1,0,0,4,{},["Gonflement articulaire","Appui douloureux"],[],[("attelle","douleur-2")],["boiterie"])
I("lesion_nerveuse","Section nerveuse / tendineuse",2,10,0,5,{},["Déficit moteur ou sensitif en aval"],[],[("pansement_compressif","stop_saignement"),("bloc","guerison")],["membre_inutilisable"])
I("ecrasement_membre","Écrasement prolongé de membre",4,0,0,8,{"fc":10},["Membre froid, tendu","Peau marbrée"],[("crush_syndrome",0.35,60,240)],[("remplissage","previent:crush_syndrome"),("garrot","previent:crush_syndrome")])
I("delabrement_membre","Délabrement de membre",4,150,0,9,{"fc":15},["Membre déchiqueté","Hémorragie mixte"],[],[("garrot","stop_saignement"),("attelle","douleur-2")],["membre_inutilisable"])
I("amputation","Amputation traumatique",5,350,0,9,{"fc":20},["Membre sectionné","Hémorragie massive"],[],[("garrot","stop_saignement"),("bloc","guerison")],["membre_inutilisable"])
I("plaie_eclat","Plaies par éclats",2,25,5,5,{"fc":5},["Multiples petits orifices","Corps étrangers"],[],[("pansement_compressif","stop_saignement")])
# ---------- Tête ----------
I("plaie_cuir_chevelu","Plaie du cuir chevelu",2,40,0,4,{},["Saignement abondant du scalp"],[],[("pansement_compressif","stop_saignement")])
I("tc_leger","Traumatisme crânien léger (commotion)",2,0,0,4,{"gcs":-1},["Perte de connaissance brève","Céphalées","Vomissements","Amnésie des faits"],[("hematome_extradural",0.05,300,900),("hematome_sous_dural",0.04,600,1500)],[("paracetamol","douleur-2")],["vision_floue"])
I("tc_grave","Traumatisme crânien grave",4,0,0,3,{"gcs":-6,"fr":-2},["GCS <= 8","Mydriase possible","Vomissements"],[("hematome_extradural",0.15,180,600),("hematome_sous_dural",0.15,300,900),("convulsions",0.15,60,600),("obstruction_va",0.30,60,300)],[("iot","previent:obstruction_va"),("canule_guedel","previent:obstruction_va")],["inconscient"])
I("fracture_crane","Fracture du crâne",3,20,0,6,{"gcs":-2},["Otorragie / rhinorrhée","Hématome en lunettes (tardif)","Embarrure"],[("hematome_extradural",0.20,180,600),("convulsions",0.05,120,600)],[("pansement_compressif","stop_saignement")])
I("lesion_cerebrale_majeure","Plaie cranio-cérébrale par projectile",5,60,0,0,{"gcs":-12,"fr":-8},["GCS 3","Mydriase bilatérale","Issue de matière cérébrale"],[("arret_respiratoire",0.70,15,90),("acr_aesp",0.40,60,240)],[("iot","previent:arret_respiratoire")],["inconscient"])
I("trauma_facial","Fracture faciale / mandibulaire",3,30,0,7,{},["Déformation du visage","Saignement dans la bouche","Malocclusion"],[("obstruction_va",0.25,60,300)],[("aspiration","previent:obstruction_va"),("pls","previent:obstruction_va")])
I("plaie_face","Plaie de la face",2,20,0,4,{},["Plaie du visage"],[],[("pansement_compressif","stop_saignement")])
I("trauma_oculaire","Traumatisme oculaire",2,0,0,6,{},["Baisse d'acuité","Œil rouge ou plaie du globe"],[],[("pansement_compressif","note:pansement occlusif des deux yeux sans compression"),("bloc","guerison")],["vision_floue"])
I("rupture_tympan","Rupture tympanique",1,0,0,3,{},["Surdité","Acouphènes","Otorragie minime"],[],[],["sourd"])
I("brulure_va","Brûlure des voies aériennes",4,0,0,6,{"spo2":-4,"fr":4},["Suie dans la bouche","Voix rauque","Poils du nez brûlés"],[("oedeme_laryngé",0.50,300,900)],[("iot","previent:oedeme_laryngé"),("o2_mhc","ralentit")])
I("inhalation_fumees","Intoxication aux fumées (CO / cyanure)",3,0,0,0,{"gcs":-2,"fc":15},["SpO2 faussement normale (CO)","Céphalées, confusion","Suie"],[("intox_cyanure_grave",0.25,120,480)],[("o2_mhc","ralentit;guerison_lente"),("hydroxocobalamine","previent:intox_cyanure_grave")])
# ---------- Cou ----------
I("plaie_vasculaire_cou","Plaie vasculaire du cou (carotide / jugulaire)",5,300,0,6,{"fc":20},["Saignement massif cervical","Hématome cervical expansif"],[("embolie_gazeuse",0.10,10,60),("obstruction_va",0.20,60,240)],[("compression_manuelle","saignement*0.2"),("pansement_hemostatique","saignement*0.2"),("bloc","guerison")],[],desc="Jamais de garrot au cou.")
I("plaie_trachee","Plaie trachéo-laryngée",4,20,0,6,{"spo2":-8,"fr":6},["Plaie soufflante cervicale","Emphysème sous-cutané","Dysphonie"],[("obstruction_va",0.40,60,300)],[("iot","previent:obstruction_va"),("cricothyroidotomie","previent:obstruction_va")])
I("fracture_larynx","Fracture du larynx",4,0,0,6,{"spo2":-6,"fr":6},["Stridor","Voix rauque","Emphysème cervical"],[("obstruction_va",0.50,60,300)],[("iot","previent:obstruction_va"),("cricothyroidotomie","previent:obstruction_va")])
I("rachis_cervical","Lésion du rachis cervical",4,0,0,6,{},["Douleur cervicale","Déficit sensitivo-moteur des 4 membres","Priapisme"],[("choc_neurogenique",0.40,30,180),("aggravation_medullaire",0.30,60,600)],[("collier_cervical","previent:aggravation_medullaire"),("matelas_coquille","previent:aggravation_medullaire")],["paralysie_possible"])
# ---------- Thorax ----------
I("fracture_cotes","Fractures de côtes",2,0,5,7,{"fr":4,"spo2":-2},["Douleur à l'inspiration","Crépitation osseuse"],[("pneumothorax_simple",0.12,60,300)],[("ketamine","douleur-4"),("morphine","douleur-5"),("paracetamol","douleur-2")])
I("volet_costal","Volet costal",4,0,10,8,{"fr":10,"spo2":-10,"fc":15},["Respiration paradoxale","Détresse respiratoire"],[("pneumothorax_simple",0.30,60,240),("hypoxie_grave",0.40,180,600)],[("o2_mhc","spo2+6"),("iot","previent:hypoxie_grave"),("ketamine","douleur-4")])
I("contusion_pulmonaire","Contusion pulmonaire",3,0,0,4,{"spo2":-6,"fr":5},["Hypoxie d'aggravation progressive","Hémoptysie possible"],[("hypoxie_grave",0.25,300,900)],[("o2_mhc","spo2+5;previent:hypoxie_grave")])
I("pneumothorax_simple","Pneumothorax",3,0,0,5,{"spo2":-6,"fr":6,"fc":10},["Murmure vésiculaire diminué d'un côté","Tympanisme","Douleur thoracique"],[("pneumothorax_compressif",0.40,90,300)],[("o2_mhc","spo2+4"),("exsufflation_aiguille","guerison"),("drainage_thoracique","guerison"),("bavu","accelere"),("iot","accelere")],desc="Toute ventilation en pression positive accélère le passage au pneumothorax compressif.")
I("pneumothorax_ouvert","Plaie thoracique soufflante",4,20,0,6,{"spo2":-10,"fr":8,"fc":15},["Plaie qui aspire et bulle à chaque inspiration"],[("pneumothorax_compressif",0.45,60,240)],[("pansement_3_cotes","transforme:pneumothorax_simple"),("o2_mhc","spo2+4")])
I("hemothorax","Hémothorax",4,0,100,6,{"spo2":-6,"fr":6,"fc":15},["Matité","Murmure vésiculaire diminué","Choc"],[("hemothorax_massif",0.25,120,420)],[("drainage_thoracique","saignement_interne*0.5"),("acide_tranexamique","saignement_interne*0.7"),("bloc","guerison")])
I("plaie_cardiaque","Plaie du cœur",5,10,150,6,{"fc":25,"tas":-20},["Plaie précordiale","Choc profond"],[("tamponnade",0.60,30,180),("acr_aesp",0.30,60,240)],[("pericardiocentese","previent:tamponnade"),("bloc","guerison")])
I("contusion_myocardique","Contusion myocardique",3,0,0,4,{"fc":20},["Douleur thoracique","Extrasystoles au scope"],[("acr_fv",0.10,30,600)],[("bloc","guerison")])
I("commotio_cordis","Commotio cordis",5,0,0,0,{},["Effondrement immédiat après un choc précordial"],[("acr_fv",1.0,0,2)],[])
I("asphyxie_traumatique","Asphyxie traumatique (compression thoracique)",4,0,0,6,{"spo2":-15,"fr":8},["Cyanose cervico-faciale","Pétéchies du visage","Hémorragies conjonctivales"],[("hypoxie_grave",0.40,60,300)],[("o2_mhc","spo2+8;previent:hypoxie_grave")])
I("poumon_blast","Blast pulmonaire",4,0,0,4,{"spo2":-12,"fr":10,"fc":10},["Hémoptysie","Détresse respiratoire retardée"],[("pneumothorax_simple",0.20,60,300),("embolie_gazeuse",0.08,60,300),("hypoxie_grave",0.30,300,900)],[("o2_mhc","spo2+6"),("bavu","accelere"),("iot","previent:hypoxie_grave")])
I("rupture_aortique","Rupture de l'isthme aortique",5,0,200,6,{"fc":25,"tas":-30},["Douleur thoracique dorsale","Asymétrie tensionnelle"],[("acr_aesp",0.60,60,300)],[("remplissage","ralentit"),("bloc","guerison")])
# ---------- Abdomen / bassin / rachis ----------
I("contusion_abdominale","Contusion abdominale",2,0,0,5,{},["Défense abdominale","Ecchymose (ceinture)"],[("hemorragie_interne_retardee",0.08,300,900)],[])
I("plaie_abdominale","Plaie abdominale pénétrante",3,20,30,6,{"fc":10},["Orifice abdominal","Défense"],[("choc_septique",0.10,900,1800)],[("pansement_compressif","stop_saignement"),("antibioprophylaxie","previent:choc_septique"),("bloc","guerison")])
I("evisceration","Éviscération",3,10,10,7,{"fc":10},["Anses intestinales extériorisées"],[("choc_septique",0.15,900,1800)],[("champ_humide","previent:choc_septique;stabilise"),("bloc","guerison")])
I("lesion_foie","Lésion du foie",4,0,120,6,{"fc":15},["Douleur hypocondre droit","Choc"],[],[("acide_tranexamique","saignement_interne*0.7"),("bloc","guerison")])
I("lesion_rate","Lésion de la rate",4,0,100,6,{"fc":15},["Douleur hypocondre gauche irradiant à l'épaule"],[],[("acide_tranexamique","saignement_interne*0.7"),("bloc","guerison")])
I("lesion_rein","Lésion du rein",3,0,40,6,{"fc":8},["Douleur lombaire","Hématurie"],[],[("bloc","guerison")])
I("perforation_digestive","Perforation digestive",3,0,10,6,{},["Douleur abdominale croissante","Ventre de bois (tardif)"],[("choc_septique",0.25,900,1800)],[("antibioprophylaxie","previent:choc_septique"),("bloc","guerison")])
I("hemorragie_gros_vaisseaux","Plaie de l'aorte / veine cave",5,0,350,6,{"fc":30,"tas":-30},["Choc foudroyant","Abdomen qui se distend"],[],[("acide_tranexamique","saignement_interne*0.8"),("bloc","guerison")])
I("fracture_bassin_stable","Fracture du bassin stable",3,0,20,8,{"fc":10},["Douleur pelvienne","Impotence"],[],[("matelas_coquille","douleur-2;stabilise")],["boiterie"])
I("fracture_bassin_instable","Fracture du bassin instable (open book)",5,0,150,9,{"fc":20},["Instabilité pelvienne (ne pas rechercher)","Hématome périnéal","Choc"],[],[("ceinture_pelvienne","saignement_interne*0.3"),("acide_tranexamique","saignement_interne*0.8"),("bloc","guerison")],["immobile"])
I("lesion_vessie","Lésion vésicale / urétrale",3,0,15,6,{},["Urétrorragie","Globe vésical"],[],[("bloc","guerison")])
I("rachis_dorsolombaire","Lésion du rachis dorso-lombaire",4,0,0,7,{},["Douleur rachidienne","Déficit des membres inférieurs"],[("aggravation_medullaire",0.25,60,600)],[("matelas_coquille","previent:aggravation_medullaire")],["paralysie_possible"])
# ---------- Brûlures et agents physiques ----------
I("brulure_1","Brûlure du 1er degré",1,0,0,3,{},["Rougeur douloureuse sans phlyctène"],[],[("refroidissement","douleur-2")],desc="Ne compte pas dans la surface brûlée.")
I("brulure_2s","Brûlure du 2e degré superficiel",2,0,0,7,{},["Phlyctènes","Fond rouge très douloureux"],[("choc_brule",1.0,600,1200)],[("refroidissement","douleur-3;stabilise"),("remplissage","previent:choc_brule"),("morphine","douleur-5")],["surface_brulee"])
I("brulure_2p","Brûlure du 2e degré profond",3,0,0,5,{},["Phlyctènes, fond blanc rosé","Sensibilité diminuée"],[("choc_brule",1.0,600,1200)],[("refroidissement","stabilise"),("remplissage","previent:choc_brule"),("morphine","douleur-5")],["surface_brulee"])
I("brulure_3","Brûlure du 3e degré",4,0,0,2,{},["Peau cartonnée blanche ou noire, insensible"],[("choc_brule",1.0,600,1200),("compartiment_brule",0.30,600,1200)],[("remplissage","previent:choc_brule"),("bloc","previent:compartiment_brule")],["surface_brulee"])
I("brulure_chimique","Brûlure chimique",3,0,0,7,{},["Lésion qui s'étend tant que le produit reste"],[("brulure_2p",0.60,60,180)],[("decontamination","previent:brulure_2p"),("lavage_abondant","previent:brulure_2p;douleur-2")])
I("brulure_oculaire_chimique","Projection chimique oculaire",3,0,0,8,{},["Œil rouge douloureux","Larmoiement"],[],[("lavage_abondant","guerison")],["vision_floue"])
I("brulure_electrique","Brûlure électrique (entrée / sortie)",3,0,0,5,{},["Petites lésions d'entrée et de sortie","Lésions profondes sous-estimées"],[("rhabdomyolyse",0.20,900,1800)],[("remplissage","previent:rhabdomyolyse")])
I("electrisation","Électrisation",3,0,0,3,{"fc":15},["Tétanisation","Troubles du rythme au scope"],[("acr_fv",0.12,0,30),("arret_respiratoire",0.05,0,10)],[])
I("envenimation","Envenimation / intoxication",3,0,0,6,{"fc":15,"tas":-10},["Douleur et œdème local","Nausées, malaise"],[("anaphylaxie",0.06,60,300),("detresse_toxique",0.15,300,900)],[("o2_mhc","ralentit")])
I("syndrome_cholinergique","Syndrome cholinergique (neurotoxique)",4,0,0,3,{"fc":-30,"fr":8,"spo2":-10},["Myosis serré","Hypersécrétion bronchique et salivaire","Fasciculations, bradycardie"],[("convulsions",0.40,60,300),("arret_respiratoire",0.35,120,600)],[("atropine","fc+30;spo2+6;ralentit"),("pralidoxime","previent:arret_respiratoire"),("decontamination","stabilise"),("midazolam","previent:convulsions")])
I("irradiation","Irradiation aiguë",3,0,0,2,{},["Nausées, vomissements précoces","Érythème"],[],[("decontamination","stabilise")],desc="Effets graves hors temps de jeu ; surtout une contrainte de décontamination.")
I("noyade","Noyade (hypoxie)",4,0,0,0,{"spo2":-20,"fr":10,"gcs":-3},["Toux, mousse aux lèvres","Râles crépitants","Hypothermie"],[("oap_noyade",0.25,300,1200),("arret_respiratoire",0.25,30,180),("hypothermie",0.30,600,1200)],[("o2_mhc","spo2+10"),("bavu","previent:arret_respiratoire"),("couverture_survie","previent:hypothermie")])

# ---------- Complications ----------
def C(*a, **k): I(*a, kind="complication", **k)
C("pneumothorax_compressif","Pneumothorax compressif",5,0,0,7,{"spo2":-20,"fc":30,"tas":-40,"fr":10},["Turgescence jugulaire","Distension thoracique unilatérale","Déviation trachéale (tardive)","Hypotension"],[("acr_aesp",0.80,60,180)],[("exsufflation_aiguille","guerison;recidive:0.3"),("thoracostomie_doigt","guerison"),("drainage_thoracique","guerison"),("bavu","accelere")])
C("hemothorax_massif","Hémothorax massif",5,0,250,6,{"spo2":-12,"tas":-30},["Choc","Matité de tout l'hémithorax"],[],[("drainage_thoracique","saignement_interne*0.6"),("transfusion","note"),("bloc","guerison")])
C("tamponnade","Tamponnade",5,0,0,6,{"tas":-40,"fc":30},["Triade de Beck : turgescence jugulaire, hypotension, bruits du cœur assourdis","Pouls paradoxal"],[("acr_aesp",0.80,60,240)],[("pericardiocentese","guerison;recidive:0.4"),("remplissage","ralentit"),("bloc","guerison")])
C("hematome_extradural","Hématome extradural",5,0,0,7,{"gcs":-1},["Intervalle libre puis aggravation","Mydriase homolatérale","Hémiplégie controlatérale"],[("engagement",0.70,180,600)],[("osmotherapie","ralentit"),("bloc","guerison")],desc="Le GCS baisse de 1 point par minute jusqu'à l'engagement.")
C("hematome_sous_dural","Hématome sous-dural aigu",5,0,0,6,{"gcs":-1},["Aggravation neurologique progressive"],[("engagement",0.50,300,900)],[("osmotherapie","ralentit"),("bloc","guerison")])
C("engagement","Engagement cérébral",5,0,0,0,{"gcs":-12,"fc":-35,"tas":40,"fr":-6},["Mydriase aréactive","Réflexe de Cushing : HTA + bradycardie","Respiration irrégulière"],[("arret_respiratoire",0.80,30,180)],[("osmotherapie","ralentit"),("iot","previent:arret_respiratoire"),("bloc","guerison")])
C("convulsions","Convulsions",4,0,0,0,{"spo2":-15,"fc":25,"gcs":-10},["Crise tonico-clonique","Morsure de langue"],[("obstruction_va",0.30,30,120)],[("midazolam","guerison"),("pls","previent:obstruction_va")])
C("obstruction_va","Obstruction des voies aériennes",5,0,0,0,{"spo2":-35,"fr":15},["Ronflement ou stridor","Tirage","Cyanose"],[("acr_aesp",0.80,120,300)],[("lva","guerison_si:inconscient"),("aspiration","guerison"),("canule_guedel","guerison"),("iot","guerison"),("cricothyroidotomie","guerison")])
C("oedeme_laryngé","Œdème laryngé (brûlure)",5,0,0,0,{"spo2":-25,"fr":10},["Stridor","Dysphonie croissante"],[("obstruction_va",0.90,60,240)],[("iot","guerison"),("cricothyroidotomie","guerison"),("corticoides","ralentit")])
C("arret_respiratoire","Arrêt respiratoire",5,0,0,0,{"fr":-99,"spo2":-50},["Pas de mouvement respiratoire","Pouls présent au début"],[("acr_asystolie",0.90,120,300)],[("bavu","guerison_tant_que_ventile"),("iot","guerison_tant_que_ventile")])
C("hypoxie_grave","Hypoxie grave",5,0,0,0,{"spo2":-20,"fc":20,"gcs":-3},["SpO2 < 85 % sous O2","Agitation puis somnolence"],[("acr_aesp",0.40,180,600)],[("iot","guerison"),("o2_mhc","ralentit")])
C("choc_neurogenique","Choc neurogénique",4,0,0,0,{"fc":-30,"tas":-40},["Hypotension + bradycardie","Peau chaude et rosée sous la lésion"],[],[("noradrenaline","guerison"),("atropine","fc+20"),("remplissage","tas+10")])
C("aggravation_medullaire","Aggravation médullaire (paralysie)",5,0,0,0,{"fr":-4},["Paralysie définitive","Si cervicale haute : arrêt respiratoire"],[("arret_respiratoire",0.25,10,60)],[("iot","previent:arret_respiratoire")],["paralysie"],desc="Déclenchée aussi par chaque déplacement du patient sans collier ni matelas.")
C("embolie_gazeuse","Embolie gazeuse",5,0,0,0,{"spo2":-20,"gcs":-6},["Collapsus brutal","Signes neurologiques focaux"],[("acr_aesp",0.60,30,180)],[("o2_mhc","ralentit"),("pls","note:décubitus latéral gauche, tête basse")])
C("embolie_graisseuse","Embolie graisseuse",4,0,0,0,{"spo2":-15,"gcs":-3,"fr":8},["Détresse respiratoire","Confusion","Pétéchies"],[("hypoxie_grave",0.40,120,600)],[("o2_mhc","ralentit"),("iot","previent:hypoxie_grave")])
C("syndrome_compartimental","Syndrome des loges",3,0,0,9,{},["Douleur disproportionnée","Loge tendue","Paresthésies"],[],[("bloc","guerison")],["membre_inutilisable"])
C("crush_syndrome","Crush syndrome (hyperkaliémie à la levée)",5,0,0,0,{"fc":-20,"tas":-30},["Troubles du rythme à la levée de compression","Urines foncées"],[("acr_fv",0.50,0,60)],[("calcium","previent:acr_fv"),("bicarbonate","ralentit"),("remplissage","ralentit")],desc="Se déclenche quand l'écrasement est levé, pas au moment du dégât.")
C("choc_brule","Choc hypovolémique du brûlé",4,0,0,0,{"fc":25,"tas":-30},["Tachycardie, hypotension","Seulement si surface brûlée >= 20 %"],[("acr_aesp",0.30,600,1200)],[("remplissage","guerison")],desc="Perte plasmatique de 2 ml/min par % de surface brûlée (2e et 3e degré).")
C("compartiment_brule","Brûlure circulaire constrictive",4,0,0,0,{"spo2":-10},["Thorax : ventilation impossible","Membre : ischémie distale"],[],[("bloc","guerison")])
C("intox_cyanure_grave","Intoxication cyanhydrique grave",5,0,0,0,{"gcs":-8,"tas":-40,"fr":-6},["Coma","Collapsus","Lactates élevés"],[("acr_aesp",0.60,60,300)],[("hydroxocobalamine","guerison")])
C("anaphylaxie","Choc anaphylactique",5,0,0,0,{"tas":-50,"fc":35,"spo2":-15},["Urticaire, œdème","Bronchospasme","Collapsus"],[("acr_aesp",0.50,120,480)],[("adrenaline","guerison"),("remplissage","ralentit"),("salbutamol","spo2+5"),("corticoides","note")])
C("detresse_toxique","Détresse respiratoire toxique",4,0,0,0,{"spo2":-15,"fr":10},["Polypnée","Hypoxie"],[("arret_respiratoire",0.20,120,600)],[("o2_mhc","ralentit"),("iot","guerison")])
C("rhabdomyolyse","Rhabdomyolyse",3,0,0,4,{},["Urines rouge foncé","Douleurs musculaires"],[("acr_fv",0.10,300,900)],[("remplissage","guerison"),("bicarbonate","ralentit")])
C("oap_noyade","Œdème pulmonaire secondaire (noyade)",4,0,0,0,{"spo2":-15,"fr":10},["Mousse rosée","Râles crépitants bilatéraux"],[("hypoxie_grave",0.50,120,600)],[("o2_mhc","ralentit"),("iot","guerison")])
C("hypothermie","Hypothermie",3,0,0,0,{"temp":-3,"fc":-10},["Frissons puis disparition","Peau froide"],[],[("couverture_survie","guerison")],desc="Aggrave les troubles de coagulation : saignements +20 % sous 35 °C.")
C("hemorragie_interne_retardee","Hémorragie interne retardée (rupture secondaire)",4,0,100,6,{"fc":15},["Aggravation hémodynamique secondaire"],[],[("acide_tranexamique","saignement_interne*0.7"),("bloc","guerison")])
C("choc_septique","Choc septique",4,0,0,0,{"temp":2,"fc":25,"tas":-30},["Fièvre","Marbrures","Hypotension"],[],[("antibioprophylaxie","ralentit"),("remplissage","tas+15"),("noradrenaline","tas+25"),("bloc","guerison")])
C("acr_fv","Arrêt cardiaque en FV / TV sans pouls (choquable)",5,0,0,0,{"rythme":"FV"},["Inconscient, ne respire pas, pas de pouls","Scope : FV ou TV"],[("acr_asystolie",0.50,240,600)],[("defibrillation","rosc:0.35"),("mce","ralentit"),("adrenaline","rosc+0.05 apres 3e choc"),("amiodarone","rosc+0.10 apres 3e choc")],["inconscient"])
C("acr_aesp","Arrêt cardiaque en AESP (non choquable)",5,0,0,0,{"rythme":"AESP"},["Inconscient, pas de pouls","Scope : rythme organisé sans pouls"],[("acr_asystolie",0.50,240,600)],[("mce","ralentit"),("adrenaline","rosc+0.10"),("bloc","note:traiter la cause (4H-4T) : seule voie de récupération en trauma")],["inconscient"])
C("acr_asystolie","Arrêt cardiaque en asystolie",5,0,0,0,{"rythme":"ASYSTOLIE"},["Scope plat (vérifier les électrodes)"],[],[("mce","ralentit"),("adrenaline","rosc+0.05")],["inconscient"])

# ---------- Tables mécanisme x zone ----------
# entrée : (blessure, chance, degat_min, groupe ou None)
# 'fallback' : blessure si rien n'est tiré et dégât >= 3
Z = {}
def zone(mech, z, fallback, *entries): Z.setdefault(mech, {})[z] = dict(fallback=fallback, entrees=[dict(blessure=e[0], chance=e[1], degat_min=e[2], groupe=(e[3] if len(e) > 3 else None)) for e in entries])

# BALLE
zone("BALLE","tete","plaie_cuir_chevelu",("lesion_cerebrale_majeure",0.45,20,"cerveau"),("fracture_crane",0.30,0,"cerveau"),("tc_leger",0.25,0,"cerveau"),("trauma_facial",0.20,0),("trauma_oculaire",0.08,0))
zone("BALLE","cou","plaie_profonde",("plaie_vasculaire_cou",0.30,0,"axe"),("plaie_trachee",0.15,0,"axe"),("rachis_cervical",0.08,15))
zone("BALLE","thorax","plaie_profonde",("pneumothorax_simple",0.35,0,"plevre"),("pneumothorax_ouvert",0.15,0,"plevre"),("hemothorax",0.30,0),("fracture_cotes",0.25,0),("contusion_pulmonaire",0.20,0),("plaie_cardiaque",0.06,25),("rachis_dorsolombaire",0.04,20))
zone("BALLE","abdomen","plaie_abdominale",("perforation_digestive",0.45,0),("lesion_foie",0.25,0,"organe"),("lesion_rate",0.15,0,"organe"),("lesion_rein",0.10,0,"organe"),("hemorragie_gros_vaisseaux",0.05,20),("rachis_dorsolombaire",0.03,20))
zone("BALLE","bassin","plaie_profonde",("fracture_bassin_stable",0.25,0),("lesion_vasculaire_jonctionnelle",0.12,0),("lesion_vessie",0.10,0))
zone("BALLE","bras","plaie_profonde",("hemorragie_arterielle",0.15,0,"vaisseau"),("hemorragie_veineuse",0.25,0,"vaisseau"),("fracture_ouverte",0.20,0),("lesion_nerveuse",0.10,0))
zone("BALLE","jambe","plaie_profonde",("hemorragie_arterielle",0.18,0,"vaisseau"),("hemorragie_veineuse",0.25,0,"vaisseau"),("fracture_ouverte",0.15,0,"os"),("fracture_femur",0.08,15,"os"),("lesion_nerveuse",0.08,0))
# ARME_BLANCHE
zone("ARME_BLANCHE","tete","plaie_cuir_chevelu",("plaie_face",0.40,0),("trauma_oculaire",0.08,0))
zone("ARME_BLANCHE","cou","plaie_superficielle",("plaie_vasculaire_cou",0.25,10,"axe"),("plaie_trachee",0.10,10,"axe"))
zone("ARME_BLANCHE","thorax","plaie_profonde",("pneumothorax_simple",0.20,10,"plevre"),("pneumothorax_ouvert",0.10,10,"plevre"),("hemothorax",0.15,10),("plaie_cardiaque",0.04,20))
zone("ARME_BLANCHE","abdomen","plaie_abdominale",("perforation_digestive",0.25,10),("evisceration",0.10,15),("lesion_foie",0.10,10,"organe"),("lesion_rate",0.06,10,"organe"))
zone("ARME_BLANCHE","bassin","plaie_profonde",("lesion_vasculaire_jonctionnelle",0.08,10))
zone("ARME_BLANCHE","bras","plaie_profonde",("hemorragie_veineuse",0.25,0,"vaisseau"),("hemorragie_arterielle",0.10,10,"vaisseau"),("lesion_nerveuse",0.20,0))
zone("ARME_BLANCHE","jambe","plaie_profonde",("hemorragie_veineuse",0.20,0,"vaisseau"),("hemorragie_arterielle",0.10,10,"vaisseau"),("lesion_nerveuse",0.12,0))
# CONTONDANT
zone("CONTONDANT","tete","contusion",("tc_leger",0.50,0,"crane"),("fracture_crane",0.12,25,"crane"),("tc_grave",0.06,35,"crane"),("plaie_cuir_chevelu",0.40,0),("trauma_facial",0.15,15),("trauma_oculaire",0.05,0))
zone("CONTONDANT","cou","contusion",("fracture_larynx",0.08,15),("rachis_cervical",0.03,25))
zone("CONTONDANT","thorax","contusion",("fracture_cotes",0.35,10),("pneumothorax_simple",0.06,20),("contusion_myocardique",0.05,20),("commotio_cordis",0.02,10))
zone("CONTONDANT","abdomen","contusion_abdominale",("lesion_rate",0.08,20,"organe"),("lesion_foie",0.06,20,"organe"))
zone("CONTONDANT","bassin","contusion",("fracture_bassin_stable",0.05,30))
zone("CONTONDANT","bras","contusion",("fracture_fermee",0.20,10,"os"),("luxation",0.05,10,"os"))
zone("CONTONDANT","jambe","contusion",("fracture_fermee",0.15,15,"os"),("luxation",0.05,10,"os"),("entorse",0.10,0,"os"))
# ECRASEMENT
zone("ECRASEMENT","tete","contusion",("tc_leger",0.45,0,"crane"),("fracture_crane",0.25,30,"crane"),("tc_grave",0.12,50,"crane"))
zone("ECRASEMENT","cou","contusion",("rachis_cervical",0.10,30),("fracture_larynx",0.08,20))
zone("ECRASEMENT","thorax","contusion",("fracture_cotes",0.60,10,"paroi"),("volet_costal",0.20,40,"paroi"),("asphyxie_traumatique",0.15,30),("contusion_pulmonaire",0.30,20),("pneumothorax_simple",0.15,20),("hemothorax",0.10,30))
zone("ECRASEMENT","abdomen","contusion_abdominale",("lesion_rate",0.20,25,"organe"),("lesion_foie",0.20,25,"organe"))
zone("ECRASEMENT","bassin","contusion",("fracture_bassin_stable",0.30,25,"os"),("fracture_bassin_instable",0.20,45,"os"))
zone("ECRASEMENT","bras","contusion",("ecrasement_membre",0.50,30),("fracture_fermee",0.40,15,"os"),("fracture_ouverte",0.10,30,"os"))
zone("ECRASEMENT","jambe","contusion",("ecrasement_membre",0.50,30),("fracture_fermee",0.40,15,"os"),("fracture_ouverte",0.10,30,"os"))
# VEHICULE
zone("VEHICULE","tete","contusion",("tc_leger",0.45,0,"crane"),("fracture_crane",0.15,30,"crane"),("tc_grave",0.12,50,"crane"),("plaie_cuir_chevelu",0.30,0))
zone("VEHICULE","cou","contusion",("rachis_cervical",0.12,25))
zone("VEHICULE","thorax","contusion",("fracture_cotes",0.50,10,"paroi"),("volet_costal",0.10,40,"paroi"),("contusion_pulmonaire",0.30,20),("pneumothorax_simple",0.20,20),("hemothorax",0.12,30),("contusion_myocardique",0.08,30),("rupture_aortique",0.03,60))
zone("VEHICULE","abdomen","contusion_abdominale",("lesion_rate",0.20,25,"organe"),("lesion_foie",0.15,25,"organe"),("lesion_rein",0.08,25,"organe"),("rachis_dorsolombaire",0.06,40))
zone("VEHICULE","bassin","contusion",("fracture_bassin_stable",0.20,25,"os"),("fracture_bassin_instable",0.12,45,"os"))
zone("VEHICULE","bras","contusion",("fracture_fermee",0.30,10,"os"),("fracture_ouverte",0.08,30,"os"),("plaie_superficielle",0.40,0))
zone("VEHICULE","jambe","contusion",("fracture_fermee",0.35,10,"os"),("fracture_femur",0.15,30,"os"),("fracture_ouverte",0.12,30,"os"),("hemorragie_arterielle",0.03,40))
# CHUTE
zone("CHUTE","jambe","contusion",("entorse",0.50,0,"os"),("fracture_fermee",0.35,15,"os"),("fracture_ouverte",0.10,35,"os"),("fracture_femur",0.10,40,"os"))
zone("CHUTE","bassin","contusion",("fracture_bassin_stable",0.25,40,"os"),("fracture_bassin_instable",0.12,60,"os"))
zone("CHUTE","abdomen","contusion",("rachis_dorsolombaire",0.15,45),("lesion_rate",0.08,50,"organe"),("lesion_rein",0.06,50,"organe"))
zone("CHUTE","thorax","contusion",("fracture_cotes",0.30,50),("pneumothorax_simple",0.10,50),("contusion_pulmonaire",0.15,50))
zone("CHUTE","tete","contusion",("tc_leger",0.40,50,"crane"),("fracture_crane",0.15,70,"crane"),("tc_grave",0.10,80,"crane"))
zone("CHUTE","cou","contusion",("rachis_cervical",0.08,60))
zone("CHUTE","bras","contusion",("fracture_fermee",0.25,30,"os"),("luxation",0.10,20,"os"))
# EXPLOSION (par zone exposée) + global
zone("EXPLOSION","tete","plaie_eclat",("tc_leger",0.40,20,"crane"),("tc_grave",0.08,60,"crane"),("trauma_oculaire",0.15,0),("brulure_2s",0.20,0))
zone("EXPLOSION","cou","plaie_eclat",("plaie_vasculaire_cou",0.05,30))
zone("EXPLOSION","thorax","plaie_eclat",("pneumothorax_simple",0.15,20),("hemothorax",0.08,30),("fracture_cotes",0.20,20),("brulure_2s",0.20,0))
zone("EXPLOSION","abdomen","plaie_eclat",("perforation_digestive",0.10,30),("lesion_foie",0.06,40,"organe"),("evisceration",0.04,60))
zone("EXPLOSION","bassin","plaie_eclat",("fracture_bassin_instable",0.05,60),("lesion_vasculaire_jonctionnelle",0.05,50))
zone("EXPLOSION","bras","plaie_eclat",("amputation",0.05,80,"membre"),("delabrement_membre",0.10,60,"membre"),("fracture_ouverte",0.15,30,"membre"),("hemorragie_arterielle",0.10,30),("brulure_2s",0.20,0))
zone("EXPLOSION","jambe","plaie_eclat",("amputation",0.05,80,"membre"),("delabrement_membre",0.10,60,"membre"),("fracture_ouverte",0.15,30,"membre"),("hemorragie_arterielle",0.10,30),("brulure_2s",0.20,0))
zone("EXPLOSION","global",None,("rupture_tympan",0.60,10),("poumon_blast",0.20,40))
# BRULURE (chaque zone exposée)
for zz in ["tete","cou","thorax","abdomen","bassin","bras","jambe"]:
    zone("BRULURE",zz,"brulure_1",("brulure_2s",0.35,5,"degre"),("brulure_2p",0.12,15,"degre"),("brulure_3",0.05,30,"degre"))
zone("BRULURE","global",None,("inhalation_fumees",0.25,10),("brulure_va",0.10,20))
# CHIMIQUE
for zz in ["cou","thorax","abdomen","bassin","bras","jambe"]:
    zone("CHIMIQUE",zz,"brulure_chimique")
zone("CHIMIQUE","tete","brulure_chimique",("brulure_oculaire_chimique",0.30,0))
zone("CHIMIQUE","global",None,("brulure_va",0.05,20))
# ELECTRIQUE
zone("ELECTRIQUE","global",None,("electrisation",1.0,0),("brulure_electrique",0.60,10))
# Systémiques
zone("TOXIQUE","global",None,("envenimation",1.0,0))
zone("NEUROTOXIQUE","global",None,("syndrome_cholinergique",1.0,0))
zone("RADIATION","global",None,("irradiation",1.0,0))
zone("NOYADE","global",None,("noyade",1.0,0))
zone("SONIQUE","global",None,("rupture_tympan",0.50,0),("tc_leger",0.30,15),("poumon_blast",0.05,40))

MECH = {  # mécanisme: (drapeaux DMG, dégât de référence, répartition par défaut des zones si non localisé, nb zones)
 "EXPLOSION": (["DMG_BLAST","DMG_BLAST_SURFACE","DMG_MISSILEDEFENSE"],40,{"thorax":3,"abdomen":2,"jambe":3,"bras":2,"tete":2,"cou":1,"bassin":1},[2,4]),
 "BALLE": (["DMG_BULLET","DMG_SNIPER","DMG_BUCKSHOT","DMG_AIRBOAT","DMG_NEVERGIB"],25,{"thorax":3,"abdomen":2,"bras":2,"jambe":2,"tete":1},[1,1]),
 "ELECTRIQUE": (["DMG_SHOCK"],20,{"bras":1},[1,1]),
 "ARME_BLANCHE": (["DMG_SLASH"],20,{"bras":3,"thorax":2,"abdomen":2,"tete":1,"cou":1,"jambe":1},[1,1]),
 "BRULURE": (["DMG_BURN","DMG_SLOWBURN","DMG_PLASMA","DMG_ENERGYBEAM"],15,{"jambe":3,"bras":2,"thorax":2,"abdomen":1,"tete":1},[1,3]),
 "CHIMIQUE": (["DMG_ACID"],15,{"bras":2,"tete":1,"thorax":1,"jambe":1},[1,2]),
 "VEHICULE": (["DMG_VEHICLE"],40,{"jambe":4,"bassin":3,"thorax":3,"tete":3,"abdomen":2,"bras":2,"cou":1},[2,4]),
 "CHUTE": (["DMG_FALL"],40,{"jambe":1},[1,1]),
 "ECRASEMENT": (["DMG_CRUSH"],30,{"thorax":2,"jambe":2,"bras":2,"bassin":1,"tete":1},[1,2]),
 "CONTONDANT": (["DMG_CLUB","DMG_PHYSGUN","DMG_GENERIC"],20,{"tete":3,"thorax":2,"bras":2,"abdomen":1,"jambe":1},[1,1]),
 "NOYADE": (["DMG_DROWN"],10,{},[0,0]),
 "NEUROTOXIQUE": (["DMG_NERVEGAS"],10,{},[0,0]),
 "TOXIQUE": (["DMG_POISON","DMG_PARALYZE"],10,{},[0,0]),
 "SONIQUE": (["DMG_SONIC"],20,{},[0,0]),
 "RADIATION": (["DMG_RADIATION"],10,{},[0,0]),
}
IGNORED = ["DMG_PREVENT_PHYSICS_FORCE","DMG_ALWAYSGIB","DMG_DROWNRECOVER","DMG_REMOVENORAGDOLL","DMG_DISSOLVE","DMG_DIRECT"]
# CHUTE : zones additionnelles par seuil de dégâts
CHUTE_SEUILS = [("jambe",0,1.0),("bassin",40,0.6),("abdomen",45,0.4),("thorax",50,0.4),("tete",50,0.4),("cou",60,0.3),("bras",30,0.3)]
SCB = {"tete":7,"cou":2,"thorax":18,"abdomen":13,"bassin":6,"bras":9,"jambe":18}
BASE = {"volume_ml":5000,"fc":75,"tas":125,"tad":75,"fr":14,"spo2":98,"temp":37.0,"gcs":15,"douleur":0,"etco2":38}
