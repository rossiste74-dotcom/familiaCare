# FamiliaApp Flutter PWA

App per la gestione della famiglia con persistenza dati, realizzata in Flutter come Progressive Web App.

## Funzionalità

- **Persone**: Gestione anagrafica delle persone della famiglia (nome, data di nascita)
- **Medicinali**: Elenco dei medicinali con descrizione e frequenza di somministrazione
- **Malattia**: Gestione episodi di malattia con:
  - Selezione persona
  - Date inizio/fine
  - Misurazioni febbre multiple (ora e valore)
  - Somministrazioni medicine multiple (ora e medicinale)

## Come eseguire l'app

### Prerequisiti
- Flutter SDK installato (https://flutter.dev/docs/get-started/install)

### Installazione dipendenze
```bash
cd familiaAppFlu
flutter pub get
```

### Esecuzione in modalità web (PWA)
```bash
flutter run -d chrome
```

### Build per produzione (PWA)
```bash
flutter build web --release
```

I file della PWA saranno nella cartella `build/web` e possono essere deployati su qualsiasi web server.

### Esecuzione su Android/iOS
```bash
flutter run
```

## Struttura del progetto

```
lib/
  ├── main.dart                 # Entry point dell'app
  ├── models/                   # Modelli dati
  │   ├── persona.dart
  │   ├── medicinale.dart
  │   └── malattia.dart
  ├── services/                 # Servizi (database)
  │   └── database_service.dart
  └── screens/                  # Schermate UI
      ├── persone_screen.dart
      ├── medicinali_screen.dart
      └── malattia_screen.dart
web/
  ├── index.html                # HTML principale per PWA
  └── manifest.json             # Manifest PWA
```

## Tecnologie utilizzate

- **Flutter**: Framework UI multi-piattaforma
- **SQLite (sqflite)**: Database locale per persistenza dati
- **Material Design**: UI moderna e professionale
- **PWA**: Progressive Web App per esecuzione su browser

## Note

L'app utilizza SQLite per la persistenza dei dati, che funziona sia su mobile che su web (tramite IndexedDB).
Per la versione web, i dati sono salvati nel browser locale.
