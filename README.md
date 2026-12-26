# ZenPlay

Jednostavan Android player za glazbu spremljenu na mobitelu. Napravljen u Flutteru, bez registracije i bez interneta.

## Grane

- `dev`: sav razvoj. Svaka promjena dolazi kroz pull request.
- `main`: samo verzije za produkciju.

## Pokretanje

Treba [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 i mobitel s Androidom 8 ili novijim.

```sh
flutter pub get
flutter run --release
```

## Provjere

```sh
flutter analyze
flutter test
flutter test integration_test   # pravo sviranje, na spojenom uređaju; tijekom zadnjeg testa ugasi ekran
```

GitHub iste provjere pokreće na svakom pull requestu, a uz njih izradi APK i isproba sviranje na emulatoru.

## Jezici

Tekstovi su u `lib/l10n/app_hr.arb`. Novi jezik dodaje se datotekom `app_<jezik>.arb` s istim ključevima.
