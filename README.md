# Thefern's Medic Mod

Addon Garry's Mod de soins réalistes pour le roleplay médical, centré sur l'intervention de terrain.
Uniquement le système de soin : pas de véhicules, pas de grades, pas de rôles. Tout soignant équipé du sac peut faire tous les gestes et donner tous les médicaments.

> **État : version 1.0 non testée en jeu.** Le code compile (LuaJIT) et la logique serveur passe un banc
> d'essai hors GMod (`tools/test/simulation.lua`), mais rien n'a encore tourné dans Garry's Mod.
> Les interfaces (roue des gestes, QTE, matériel visible sur le patient, scope posé, débriefing, effets
> d'écran) n'ont jamais été affichées : attendez-vous à devoir ajuster des positions et des vitesses.
> Les images d'imagerie et les sons sont **provisoires** (générés par script).

## Installation

1. Copier le dossier dans `garrysmod/addons/thefern-s-medic-mod/`.
2. Redémarrer le serveur. La console affiche `[Medic] Thefern's Medic Mod v1.0.0 chargé`.
3. Donner le **Sac d'intervention** (`weapon_medic_sac`) aux soignants. Le **DAE** (`weapon_medic_dae`)
   peut être laissé au grand public. Les appareils d'hôpital (`medic_radio`, `medic_scanner`, `medic_irm`,
   `medic_bloc`) se posent depuis le menu des entités (catégorie *Medic Mod*, admins).
4. Images et sons : sans ID Workshop configuré, le serveur les envoie aux clients (`resource.AddSingleFile`).
   Pour un serveur public, publiez le contenu sur le Workshop et mettez son ID dans `MEDIC.Config.WorkshopID`.

## Tester en solo

1. Copiez le dossier de l'addon dans `steamapps/common/GarrysMod/garrysmod/addons/` (le dossier doit
   contenir directement `lua/`, `materials/`, `sound/`).
2. Lancez Garry's Mod, *Nouvelle partie*, carte `gm_construct`, mode Sandbox, 1 joueur.
3. Ouvrez le menu Q > onglet **Utilitaires** > **Medic Mod** > **Banc de test**
   (ou tapez `medic_test` dans la console, touche `²`).
4. Cliquez **Me donner le sac d'intervention** puis **Créer un mannequin devant moi**.
   Le mannequin est aussi dans le menu Q > Entités > *Medic Mod* > *Mannequin de test*.
5. Visez le mannequin et blessez-le : choisissez une blessure (zone, côté) et **Infliger**, ou un type de
   dégât et **Simuler le dégât**, ou tirez-lui simplement dessus avec une arme.
6. Avec le sac en main, **visez une partie du corps du mannequin** (elle s'entoure de bleu et un panneau
   indique ce qu'on y voit), puis :
   - **clic gauche** : roue des gestes de cette zone (examiner, garrot, pansement, VVP...) ;
   - **clic droit** : roue du patient (bilan ABCDE, gestes globaux, médicaments, moniteur, écho, dossier,
     débriefing) ; sans patient visé, clic droit = se soigner soi-même ;
   - **R** : dossier complet (fenêtre avec journal, scope en grand, défibrillateur).
   Dans la roue : bougez la souris vers un secteur et cliquez, ou tapez 1 à 8. Clic droit : retour.
   Chaque geste se fait en **QTE** ; clic droit pendant un geste : annuler.
7. Pour l'imagerie d'hôpital, posez une *Radiographie*, un *Scanner*, une *IRM* ou un *Bloc opératoire*
   (menu Q > Entités > Medic Mod) à côté du mannequin, puis appuyez sur Utiliser (E) sur l'appareil.
8. Pour ressentir les effets du blessé, ne visez rien et cliquez **Infliger** : la blessure vous vise vous-même.
9. `medic_etat` dans la console affiche tout l'état interne de la cible (blessures cachées, complications
   programmées, causes réversibles d'un arrêt).

Les mannequins se comportent comme des joueurs côté soins (blessures, constantes, arrêt, mort), mais
restent toujours au sol et n'ont pas d'effets d'écran.

## Ce que fait l'addon

### Blessures
- Chaque dégât GMod est classé en mécanisme (balle, arme blanche, contondant, chute, explosion, brûlure,
  chimique, électrique, noyade, toxique, neurotoxique, radiation, écrasement, véhicule, sonique).
- La zone vient du *hitgroup* pour les balles, de l'os le plus proche sinon ; le côté gauche/droit est
  calculé depuis le point d'impact.
- 67 blessures et 30 complications, tirées par zone avec des pourcentages, plusieurs blessures possibles
  par tir, chances des lésions graves multipliées par la quantité de dégâts (snipers plus graves,
  chevrotine plus dispersée).
- Les complications arrivent après un délai si rien n'est fait (pneumothorax → compressif → arrêt cardiaque ;
  TC → hématome extradural → engagement ; fracture du fémur → embolie graisseuse ; écrasement → crush
  syndrome à la levée...). Les gestes et médicaments les préviennent, les ralentissent ou les accélèrent.
- Balle dans la tête : réglable (`BalleTeteMortelle` = `"sniper"` par défaut, `"toutes"`, `"aucune"`).

### Physiologie
Volume sanguin (saignements externes et internes, par blessure), classes de choc hémorragique, FC, TA,
FR, SpO2, température, EtCO2, Glasgow, douleur, rythme cardiaque. Hypotension = saignement plus lent ;
hypothermie et remplissage excessif = coagulopathie. Les PV GMod ne baissent plus (configurable) : c'est
l'état du patient qui décide de l'inconscience, de l'arrêt et de la mort.

### Arrêt cardiaque
FV, TV sans pouls, AESP, asystolie. Massage (qualité = moins de souffrance cérébrale), ventilation,
défibrillateur DAE (analyse, choc recommandé ou non) ou manuel (énergie, charge, synchronisation pour la
cardioversion), adrénaline toutes les 4 min, amiodarone après le 3e choc. Les causes réversibles (4H-4T)
non traitées empêchent presque toute reprise : il faut exsuffler le pneumothorax, ponctionner la
tamponnade, remplir le patient...

### Interaction : viser, roue, QTE
- **Viser le corps** : la zone visée (tête, cou, thorax G/D, abdomen, bassin, bras et jambes G/D) est
  repérée sur le squelette du modèle ; un panneau montre le saignement et le matériel déjà posé.
- **Roue radiale** sans curseur : la vue est figée, la souris choisit un secteur. Médicaments rangés par
  catégorie (arrêt / cardio, douleur, intubation, antidotes, remplissage...), puis dose et voie. Les voies
  IV / IO sont grisées tant qu'il n'y a pas d'abord.
- **Chaque geste est une suite de QTE** (le soignant s'accroupit, la vue reste sur le patient) :
  - *cible* : amener le viseur sur les points et cliquer avant qu'ils ne disparaissent ;
  - *jauge* : cliquer quand l'aiguille passe dans le vert (VVP, intubation, exsufflation) ;
  - *maintenir* : garder le clic et relâcher dans le vert (serrer un garrot, pousser une seringue IV) ;
  - *suivre* : garder le viseur dans un cercle qui bouge (gestes de précision : intubation, drain).
  Le serveur valide chaque épreuve et répond à chaque fois : plus de blocage. Trois ratés : le geste échoue.
- **Gestes continus au rythme** : MCE en cliquant à 100-120/min (métronome affiché), BAVU une insufflation
  toutes les 6 s, compression manuelle en maintenant le clic. L'efficacité affichée change vraiment la
  perfusion du massage, la souffrance cérébrale et les chances de RACS.
- **Matériel visible par tous** sur le patient : garrot, pansements, minerve, attelles, attelle de traction,
  ceinture pelvienne, matelas coquille, couverture de survie, masque O2 et bouteille, BAVU qui se gonfle,
  sonde d'intubation, VVP / IO avec pied à perfusion et poche (rouge si transfusion), électrodes et DAE,
  drain thoracique et bocal. Le sang coule des plaies qui saignent.
- **Scope posé au sol** à côté de la tête, avec un écran animé (ECG, SpO2, PNI, EtCO2), un **bip au rythme
  du cœur** dont la hauteur suit la SpO2 et des **alarmes** audibles autour.
- **Soignants animés** : accroupis pendant les gestes, mouvements de massage et d'insufflation.
- **Débriefing** en fin d'intervention (décès, bloc, soin complet) ou à la demande : score sur 100 et
  mention, délais clés (premier geste, premier bilan, contrôle des hémorragies, premier MCE, premier choc,
  première adrénaline), erreurs (adrénaline 1 mg sur pouls, morphine chez un hypotendu, choc sur rythme
  non choquable...), chronologie complète et résumé à copier.

### Soins (fiche d'intervention)
- **Bilan** ABCDE : conscience (AVPU, Glasgow), voies aériennes, ventilation (FR, auscultation),
  circulation (pouls, TRC, hémorragies), neuro (pupilles, motricité), EVA, température, glycémie, surface
  brûlée, examen de chaque zone. Le serveur ne renvoie que ce qu'un soignant observerait.
- **Gestes** (avec durée, zone et côté) : compression, pansements compressif et hémostatique, garrots,
  ceinture pelvienne, chest seal, exsufflation, thoracostomie, drain, péricardiocentèse, LVA, aspiration,
  Guedel, PLS, O2, BAVU, intubation (induction obligatoire chez un patient réactif), cricothyroïdotomie,
  MCE, VVP, IO, collier, matelas, attelles, refroidissement, lavage, couverture... Dispositifs retirables.
- **Pharmacie** : 24 produits avec présentations, doses, voies (IV, IO, IM, IN, SC, PO, inhalé), délai
  d'action par voie, durée d'effet, effets sur les constantes, surdosages (morphine → apnée, adrénaline en
  bolus sur cœur qui bat → TV...), antidotes (naloxone, flumazénil), perfusions (remplissage, transfusion)
  et PSE de noradrénaline.
- **Scope** : ECG animé (vrais rythmes : sinusal, tachy/brady, FA, ESV, hyperkaliémie, BAV3, TV, FV,
  AESP, asystolie, artefact de massage), pléthysmographie, capnographie, PNI manuelle ou automatique,
  alarmes visuelles et sonores, bip QRS dont la hauteur suit la SpO2. Épinglable à l'écran.
- **Journal** partagé entre soignants (fiche de transmission).
- **Transport** : traîner un patient au sol jusqu'à l'hôpital.

### Imagerie
Échographie de terrain (eFAST ou par zone), radio, scanner (fenêtres parenchyme / os / poumon,
body-scanner) et IRM (refusée si métal) à l'hôpital. Chaque blessure laisse ses calques au bon endroit,
du bon côté, avec une opacité qui dépend du sang perdu par cette blessure ; les dispositifs posés (drain,
sonde, attelle...) apparaissent aussi. Compte rendu optionnel (`ImagerieCompteRendu`).

### Ressenti du blessé
Vision qui se désature et se rétrécit avec le choc et l'hypoxie, voile rouge au rythme du cœur quand la
douleur est forte, flou (TC, vision), couleurs qui dérivent sous kétamine, acouphènes après une explosion,
battements de cœur, boiterie, impossibilité de courir, de tirer avec les deux bras blessés, chute au sol
(ragdoll) en cas d'inconscience ou de paralysie, écran noir et possibilité d'abandonner après un délai.

## Configuration
**En jeu (admins)** : menu Q > Utilitaires > Medic Mod > **Configuration** (ou `medic_config`), avec les
présets **Arcade**, **Réaliste** et **Simulation**. Les valeurs sont enregistrées dans
`data/medic/config.json` et priment sur le fichier Lua.

Tout le reste est dans `lua/medic/sh_config.lua` (commenté). Pour ne pas perdre vos réglages lors d'une mise à jour,
créez `lua/medic_config_perso.lua` dans un addon à vous et surchargez les valeurs :
```lua
MEDIC.Config.Langue = "en"
MEDIC.Config.EchelleTemps = 2       -- complications deux fois plus lentes
MEDIC.Config.BalleTeteMortelle = "toutes"
```

## Commandes admin (console)
`medic_soigner [joueur]`, `medic_blesser <blessure> [zone] [G|D] [joueur]`, `medic_acr <FV|TVSP|AESP|ASYSTOLIE> [joueur]`,
`medic_etat [joueur]` (état interne détaillé), `medic_blessures` (liste des identifiants), `medic_test` (banc de test),
`medic_config` (configuration en jeu). Pour tous : `medic_debrief` (débriefing du patient visé),
`medic_dernier_debrief` (rouvrir le dernier), `medic_fiche` (dossier du patient visé).
Sans joueur, la commande vise le joueur regardé, sinon vous-même.

## Hooks pour les développeurs
| Hook | Usage |
|---|---|
| `MEDIC_PeutSoigner(soignant, patient, action)` | `false` pour refuser (ex : réserver l'intubation à vos médecins). |
| `MEDIC_PeutBlesser(ply, dmginfo)` | `false` pour ignorer un dégât. |
| `MEDIC_ImagingCanRun(ply, patient, examen)` | `false` pour refuser un examen. |
| `MEDIC_BlessureAjoutee`, `MEDIC_BlessureGuerie`, `MEDIC_ACR`, `MEDIC_RACS`, `MEDIC_Deces`, `MEDIC_Geste`, `MEDIC_GesteEchoue`, `MEDIC_Medicament`, `MEDIC_Examen`, `MEDIC_Choc`, `MEDIC_Surdosage`, `MEDIC_ImagingDone`, `MEDIC_AuSol`, `MEDIC_Releve` | Notifications (dossier patient, logs, économie...). |
| `MEDIC_ActionLancee`, `MEDIC_QTEResultat`, `MEDIC_GesteRate`, `MEDIC_DebriefTermine(patient, data)` | Actions, QTE et débriefing (récompenses, statistiques, classements...). |

## Langues
Français et anglais complets : interface, blessures, gestes, médicaments (doses, indications,
contre-indications), signes cliniques, comptes rendus d'imagerie, débriefing et configuration.
Seules les notes pédagogiques des gestes (info-bulles) restent en français.

## Données et outils
- `tools/data.py` + `tools/imagerie.py` → `python3 tools/gen.py` régénère `lua/medic/sh_donnees.lua` et
  `tools/medic_blessures.json`. Ne modifiez pas `sh_donnees.lua` à la main.
- `python3 tools/gen_images.py` régénère les 490 images provisoires et les sons. Pour les remplacer par de
  vrais dessins, gardez les mêmes chemins ; les calques ont la taille de leur ancre (voir `imagerie.py`).
- `luajit tools/test/simulation.lua` : banc d'essai hors jeu (bouchons de l'API GMod, 12 scénarios dont QTE, rythme du massage, débriefing, présets et anglais).

## Avertissement
Jeu de rôle uniquement. Les doses et conduites à tenir s'inspirent des protocoles préhospitaliers, sont
simplifiées et ne doivent jamais servir en situation réelle.
