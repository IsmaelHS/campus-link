# CampusLink

Application mobile de communication et de ressources pédagogiques pour
l'EMIG (M2 OIGL, mini-projet Binôme 3). Flutter + Firebase.

**Membres :** Habibou Souley Ismael (13M2026), Halilou Mamane Khalid (14M2026)

## Fonctionnalités

- Inscription et connexion (Firebase Authentication), trois rôles :
  étudiant, délégué, enseignant.
- Messagerie : groupes par classe et par matière, messages en temps réel,
  images, statut en ligne/hors ligne (`onDisconnect`).
- Ressources : dépôt de PDF (délégués et enseignants), filtres
  (filière, matière, année, type), recherche, favoris, lecture hors ligne.

## Architecture

| Donnée                                                      | Service Firebase  |
| ----------------------------------------------------------- | ----------------- |
| Profils, métadonnées des documents, PDF (en morceaux)       | Firestore         |
| Groupes, messages, images (base64), présence, copie du rôle | Realtime Database |
| Comptes                                                     | Authentication    |

Choix technique : Firebase Storage et Cloud Functions exigent le forfait
Blaze. Les images (compressées, base64) et les PDF (3 Mo max, découpés en
morceaux de 700 Ko) sont donc stockés dans les bases. En production, on
utiliserait Storage.

Code : `lib/models`, `lib/services`, `lib/screens`.

## Rôles

| Action                                | Étudiant | Délégué   | Enseignant         |
| ------------------------------------- | -------- | --------- | ------------------ |
| Lire groupes et messages de sa classe | oui      | oui       | toutes les classes |
| Écrire des messages                   | oui      | oui       | oui                |
| Créer un groupe                       | non      | sa classe | toutes             |
| Déposer un PDF                        | non      | oui       | oui                |
| Supprimer un PDF                      | non      | les siens | tous               |

Chacun s'inscrit comme étudiant. Les rôles délégué et enseignant sont
attribués par un administrateur dans `users/{uid}.role` (Firestore) **et**
`roles/{uid}/role` (Realtime Database).

## Règles de sécurité

Commentées dans `firestore.rules` et `database.rules.json`.

```bash
firebase deploy --only firestore:rules,database --project <PROJECT_ID>
```

## Installation

Prérequis : Flutter, Firebase CLI, FlutterFire CLI.

```bash
git clone <URL_DU_DEPOT> && cd campus-link
flutter pub get
flutterfire configure --platforms=android   # génère les fichiers secrets
flutter run
```

`google-services.json`, `firebase_options.dart`, `key.properties` et les
keystores sont ignorés par Git. Créez votre propre projet Firebase
(Authentication e-mail/mot de passe, Realtime Database, Firestore).

## Tests

```bash
flutter analyze
flutter test
```

## APK signé

Créer `android/key.properties` (storePassword, keyPassword, keyAlias,
storeFile), puis :

```bash
flutter build apk --release
```
