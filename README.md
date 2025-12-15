# FamiliaApp - Gestione Sanitaria Familiare

App Flutter PWA per gestire lo stato di salute della famiglia: persone, malattie, misurazioni febbre e somministrazioni medicinali.

## 🚀 Funzionalità

- ✅ **Gestione Persone**: Anagrafica familiare con calcolo età automatico
- ✅ **Gestione Medicinali**: Farmaci con descrizione e frequenza
- ✅ **Gestione Malattie**: Storico malattie per persona
- ✅ **Misurazioni Febbre**: Tracciamento temperatura con grafico andamento
- ✅ **Somministrazioni**: Timer per prossima dose di medicinale
- ✅ **Autenticazione Firebase**: Login sicuro multi-utente
- ✅ **Sincronizzazione Cloud**: Dati salvati su Firebase Firestore

## 📱 Demo Online

🌐 **[Prova l'app](https://srossi-eng.github.io/familiaApp/)**

## 🔐 Sicurezza e Privacy

- Password criptate con Firebase Auth
- Dati isolati per utente (ogni utente vede solo i propri dati)
- Connessione HTTPS obbligatoria
- Conformità GDPR
- Token di sessione con scadenza automatica

## 🛠️ Tecnologie

- **Flutter** 3.24.5
- **Firebase Authentication** - Login sicuro
- **Cloud Firestore** - Database NoSQL cloud
- **FL Chart** - Grafici interattivi
- **SharedPreferences** - Fallback offline

## 📦 Installazione Locale

### Prerequisiti
- Flutter SDK 3.0+
- Account Google (per Firebase)
- Chrome (per sviluppo web)

### Setup

1. **Clona il repository**
```bash
git clone https://github.com/srossi-eng/familiaApp.git
cd familiaApp
```

2. **Installa le dipendenze**
```bash
flutter pub get
```

3. **Configura Firebase** (vedi [FIREBASE_SETUP.md](FIREBASE_SETUP.md))
```bash
# Installa FlutterFire CLI
dart pub global activate flutterfire_cli

# Configura Firebase
flutterfire configure
```

4. **Avvia l'app**
```bash
flutter run -d chrome
```

## 📖 Guida Utilizzo

### Primo Accesso
1. Registra un account con email e password
2. Accedi con le tue credenziali
3. I dati saranno sincronizzati automaticamente

### Gestione Dati
1. **Persone**: Aggiungi membri della famiglia
2. **Medicinali**: Inserisci farmaci con frequenza
3. **Malattie**: Crea malattia associata a persona
4. **Dettaglio Malattia**: Aggiungi misurazioni e somministrazioni

### Funzionalità Avanzate
- **Grafico Febbre**: Visualizza andamento temperatura
- **Timer Medicinali**: Vedi quando assumere prossima dose
- **Storico Completo**: Tutti i dati salvati nel cloud

## 🌟 Caratteristiche Tecniche

### Persistenza Dati
- **Firebase Firestore** per utenti autenticati
- **SharedPreferences** come fallback locale
- Sincronizzazione automatica tra dispositivi

### Struttura Dati Firestore
```
users/{userId}/
  ├── persone/{personaId}
  ├── medicinali/{medicinaleId}
  └── malattie/{malattiaId}
      ├── misurazioni: []
      └── somministrazioni: []
```

## 🚀 Deploy

### GitHub Pages
Il progetto è configurato per deploy automatico su GitHub Pages:
```bash
flutter build web --release
git checkout gh-pages
# Copia build/web/* nella root
git push origin gh-pages
```

### Firebase Hosting
```bash
firebase init hosting
firebase deploy
```

## 📄 Licenza

Progetto open source - Usa liberamente

## 👨‍💻 Autore

**srossi-eng** - [GitHub](https://github.com/srossi-eng)
