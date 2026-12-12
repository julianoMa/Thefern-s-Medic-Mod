# Thefern's Medic Mod

Addon Garry's Mod de soins réalistes pour le roleplay médical, centré sur l'intervention de terrain.
Uniquement le système de soin : pas de véhicules, pas de grades, pas de métiers imposés.

> **État : version 1.0 non testée en jeu.** Le code compile (LuaJIT) et la logique serveur passe un banc
> d'essai hors GMod (`tools/test/simulation.lua`), mais rien n'a encore tourné dans Garry's Mod.
> Les interfaces (fiche, scope, visionneuse d'imagerie, effets d'écran) n'ont jamais été affichées.
> Les images d'imagerie et les sons sont **provisoires** (générés par script).

## Installation

1. Copier le dossier dans `garrysmod/addons/thefern-s-medic-mod/`.
2. Redémarrer le serveur. La console affiche `[Medic] Thefern's Medic Mod v1.0.0 chargé`.
3. Donner le **Sac d'intervention** (`weapon_medic_sac`) aux soignants. Le **DAE** (`weapon_medic_dae`)
   peut être laissé au grand public. Les appareils d'hôpital (`medic_radio`, `medic_scanner`, `medic_irm`,
   `medic_bloc`) se posent depuis le menu des entités (catégorie *Medic Mod*, admins).
4. Images et sons : sans ID Workshop configuré, le serveur les envoie aux clients (`resource.AddSingleFile`).
   Pour un serveur public, publiez le contenu sur le Workshop et mettez son ID dans `MEDIC.Config.WorkshopID`.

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
Tout est dans `lua/medic/sh_config.lua` (commenté). Pour ne pas perdre vos réglages lors d'une mise à jour,
créez `lua/medic_config_perso.lua` dans un addon à vous et surchargez les valeurs :
```lua
MEDIC.Config.Langue = "en"
MEDIC.Config.EchelleTemps = 2       -- complications deux fois plus lentes
MEDIC.Config.BalleTeteMortelle = "toutes"
```

## Commandes admin (console)
`medic_soigner [joueur]`, `medic_blesser <blessure> [zone] [G|D] [joueur]`, `medic_acr <FV|TVSP|AESP|ASYSTOLIE> [joueur]`,
`medic_etat [joueur]` (état interne détaillé), `medic_blessures` (liste des identifiants).
Sans joueur, la commande vise le joueur regardé, sinon vous-même.

## Hooks pour les développeurs
| Hook | Usage |
|---|---|
| `MEDIC_PeutSoigner(soignant, patient, action)` | `false` pour refuser (ex : réserver l'intubation à vos médecins). |
| `MEDIC_PeutBlesser(ply, dmginfo)` | `false` pour ignorer un dégât. |
| `MEDIC_NiveauOperateur(ply)` | `"medecin"` ou `"infirmier"` (sensibilité de l'échographie). |
| `MEDIC_ImagingCanRun(ply, patient, examen)` | `false` pour refuser un examen. |
| `MEDIC_BlessureAjoutee`, `MEDIC_BlessureGuerie`, `MEDIC_ACR`, `MEDIC_RACS`, `MEDIC_Deces`, `MEDIC_Geste`, `MEDIC_Medicament`, `MEDIC_Surdosage`, `MEDIC_ImagingDone`, `MEDIC_AuSol`, `MEDIC_Releve` | Notifications (dossier patient, logs, économie...). |

## Langues
Français complet. Anglais : interface, noms des blessures, gestes et médicaments. Les signes cliniques,
comptes rendus d'imagerie et libellés de doses restent en français tant qu'ils ne sont pas ajoutés aux
tables `signes` / `cr` de `lua/medic/lang/en.lua`.

## Données et outils
- `tools/data.py` + `tools/imagerie.py` → `python3 tools/gen.py` régénère `lua/medic/sh_donnees.lua` et
  `tools/medic_blessures.json`. Ne modifiez pas `sh_donnees.lua` à la main.
- `python3 tools/gen_images.py` régénère les 490 images provisoires et les sons. Pour les remplacer par de
  vrais dessins, gardez les mêmes chemins ; les calques ont la taille de leur ancre (voir `imagerie.py`).
- `luajit tools/test/simulation.lua` : banc d'essai hors jeu (bouchons de l'API GMod, 8 scénarios).

## Avertissement
Jeu de rôle uniquement. Les doses et conduites à tenir s'inspirent des protocoles préhospitaliers, sont
simplifiées et ne doivent jamais servir en situation réelle.
