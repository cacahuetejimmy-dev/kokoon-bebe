# Kokoon Bébé

App familiale de suivi pédiatrique (Flutter, iPhone et Android, Firebase région Paris).

- Questions à poser au pédiatre, agenda multi-RDV, mode consultation (accord, enregistrement, questions), compte-rendu complétable après coup.
- Deux parents synchronisés, invités (nounou, mamie, crèche) avec accès limité.
- Hors connexion d'abord, chiffrement de bout en bout des photos, vidéos et sons.

## Développement

```
flutter pub get
flutter analyze
flutter test
```

Règles de sécurité Firestore : `firestore.rules`.

## Montre (Wear OS)

`wear/` contient l'appli de montre (Kotlin, Compose), un projet Gradle séparé. Même identifiant et même clé que l'appli Android : c'est obligatoire pour échanger des données.

- La montre dépose chaque saisie dans `/kokoon/entry/<id>` ; le téléphone (`WatchLink.kt`) réveille `lib/features/watch/watch_sync.dart`, même appli fermée, qui écrit dans le journal puis répond par `/kokoon/state`.
- Une saisie reste sur la montre jusqu'à la confirmation du téléphone.
- Tests, captures sur émulateur et APK : `.github/workflows/montre.yml`.
