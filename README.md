# FamiliaCare - Gestione Sanitaria Familiare

App Flutter PWA intelligente per la gestione completa della salute familiare con analisi automatica delle terapie e reminder programmati.

## 🚀 Funzionalità

### 👥 Gestione Base
- ✅ **Gestione Persone**: Anagrafica familiare con calcolo età automatico
- ✅ **Gestione Medicinali**: Farmaci con descrizione e frequenza
- ✅ **Gestione Malattie**: Storico completo malattie per persona con date inizio/fine
- ✅ **Misurazioni Febbre**: Tracciamento temperatura con grafico andamento interattivo
- ✅ **Somministrazioni**: Registro completo somministrazioni medicinali

### 🤖 Funzionalità Intelligenti (NUOVO)
- ✨ **Analisi Automatica Terapie**: Parsing intelligente del testo con riconoscimento di dosaggio, frequenza e durata
- ⏰ **Reminder Automatici**: Generazione automatica di promemoria basati sul testo della terapia
- 📋 **Gestione Regole Terapia**: Sistema personalizzabile di regole con regex per analisi terapie
- 📅 **Calendario Reminder**: Vista calendario con promemoria organizzati (Oggi/Prossimi/Calendario)
- 🎯 **Schedulazione Intelligente**: Calcolo automatico orari e date per assunzione farmaci
- ⚕️ **Ciclo Vita Malattie**: Possibilità di terminare malattie con data fine specifica

### 📊 Grafico Febbre Intelligente (NUOVO v1.2.0)
- 🎨 **Visualizzazione Medicine**: Legenda colorata con nomi antipiretici e antibiotici
- 📍 **Marker Somministrazioni**: Pallini colorati sul grafico che segnano quando è stata assunta la medicina
- 🏥 **Filtraggio per Categoria**: Mostra solo antipiretici e antibiotici nel grafico
- 📝 **Categorizzazione Medicinali**: Dropdown per classificare farmaci (Antipiretico, Antibiotico, Antidolorifico, etc.)
- 🔗 **Correlazione Febbre-Medicina**: Visualizza facilmente la relazione tra temperatura e assunzione farmaci

### 🔐 Sicurezza & Cloud
- ✅ **Autenticazione Firebase**: Login sicuro multi-utente
- ✅ **Sincronizzazione Cloud**: Dati salvati su Firebase Firestore
- ✅ **Fallback Offline**: SharedPreferences per funzionamento senza connessione

## 📱 Demo Online

🌐 **[Prova l'app](https://srossi-eng.github.io/familiaApp/)**

## 🔐 Sicurezza e Privacy

- Password criptate con Firebase Auth
- Dati isolati per utente (ogni utente vede solo i propri dati)
- Connessione HTTPS obbligatoria
- Conformità GDPR
- Token di sessione con scadenza automatica

## 🛠️ Tecnologie

- **Flutter** 3.24.5 - Framework UI cross-platform
- **Firebase Authentication** 5.7.0 - Login sicuro
- **Cloud Firestore** 5.6.12 - Database NoSQL cloud
- **FL Chart** 0.66.2 - Grafici interattivi temperatura
- **flutter_svg** 2.0.10 - Supporto loghi SVG
- **intl** 0.19.0 - Localizzazione italiana e formattazione date
- **SharedPreferences** 2.5.3 - Persistenza locale e fallback offline

### Architettura
- **Services Layer**: Database, Reminder, Rules, TherapyParser
- **Models**: Malattia, Persona, Medicinale, TherapyRule, ReminderSchedule
- **Screens**: Home, Persone, Medicinali, Malattie, Reminder, Impostazioni, Rules
- **Widgets**: SimpleCalendar, TemperatureChart, PersonCard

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
3. I dati saranno sincronizzati automaticamente su cloud

### Workflow Completo
1. **Persone**: Aggiungi membri della famiglia con data di nascita
2. **Medicinali**: Inserisci farmaci disponibili
   - **NUOVO**: Seleziona la categoria (Antipiretico, Antibiotico, Antidolorifico, etc.)
   - Antipiretici e antibiotici appariranno nel grafico febbre
3. **Malattie**: Crea malattia associata a una persona
4. **Dettaglio Malattia**: 
   - Aggiungi descrizioni e note
   - Inserisci terapie (es. "Tachipirina 500mg ogni 6 ore per 3 giorni")
   - L'app genererà **automaticamente** i reminder programmati
   - **NUOVO GRAFICO**: 
     - Aggiungi misurazioni febbre
     - Registra somministrazioni medicinali
     - Visualizza il **grafico con legenda colorata** delle medicine
     - I **marker colorati** mostrano quando è stata assunta ogni medicina
     - **Correlazione visuale** tra temperatura e somministrazioni
5. **Reminder**: Visualizza promemoria nella schermata dedicata
   - Tab **Oggi**: Reminder di oggi con check completamento
   - Tab **Prossimi**: Tutti i reminder futuri
   - Tab **Calendario**: Vista mensile con selezione date
6. **Termina Malattia**: Imposta data fine quando la persona guarisce

### Sistema Regole Terapia (Avanzato)
1. Vai in **Impostazioni** → **Regole Terapia**
2. Visualizza le 11 regole predefinite già attive
3. Abilita/disabilita regole esistenti con l'interruttore
4. Crea nuove regole personalizzate con il pulsante **"+"**
5. Testa le regole scrivendo terapie nel dettaglio malattia
6. Consulta [GUIDA_REGOLE_TERAPIA.md](GUIDA_REGOLE_TERAPIA.md) per approfondimenti

### Esempi Terapie Riconosciute
```
✅ Tachipirina 500mg ogni 6 ore per 3 giorni
   → Genera 12 reminder (4 al giorno × 3 giorni)

✅ Antibiotico 2 compresse 3 volte al giorno per 1 settimana
   → Genera 21 reminder (3 al giorno × 7 giorni)

✅ Sciroppo 5ml ogni 8 ore per 5 giorni
   → Genera 15 reminder (3 al giorno × 5 giorni)
```

## 🌟 Caratteristiche Tecniche

### Analisi Intelligente Terapie
- **TherapyParser**: Servizio asincrono che analizza testo terapie
- **11 Regole Predefinite**: Riconoscimento dosaggio, frequenza, durata, orari
- **Pattern Regex Dinamici**: Sistema espandibile di pattern personalizzabili
- **Tipi Regole**: Dosaggio, Frequenza, Durata, Orario, Interazione, Dose Massima
- **Azioni**: Reminder, Alert, Suggestion, Block, Track

### Generazione Automatica Reminder
- **Calcolo Intelligente**: Estrae intervallo ore e durata dal testo
- **Scheduling Flessibile**: Supporta "ogni X ore" e "X volte al giorno"
- **Date Range**: Genera promemoria per tutta la durata della terapia
- **Notifiche**: Badge e visualizzazione calendario con eventi

### Grafico Febbre Intelligente (v1.2.0)
- **Palette Colori**: 8 colori distinti per differenziare le medicine
- **Legenda Dinamica**: Mostra solo medicinali effettivamente somministrati
- **Marker Colorati**: Pallini con bordo colorato indicano somministrazioni
- **Mapping Temporale**: Associa somministrazioni al momento più vicino nel grafico (entro 3 ore)
- **Filtraggio Categorie**: Visualizza solo antipiretici e antibiotici
- **Correlazione Visuale**: Facile identificazione della relazione febbre-farmaco

### Categorizzazione Medicinali
- **7 Categorie Predefinite**:
  - 🔴 Antipiretico (Tachipirina, Ibuprofene, Paracetamolo)
  - 🔵 Antibiotico (Amoxicillina, Azitromicina, Flemoxina)
  - 🟢 Antidolorifico (Aspirina, Ketoprofene)
  - 🟠 Antitussivo (Bisolvon, Tachipirin tosse)
  - 🟣 Antistaminico (Istamin, Polaramine)
  - 🟡 Antiemetico (Motilium, Plasil)
  - ⚪ Altro (Categoria generica)
- **Dropdown Interfaccia**: Selezione facile durante creazione/modifica medicinale
- **Persistenza Firebase**: Salvataggio automatico della categoria in cloud

### Persistenza Dati
- **Firebase Firestore** per utenti autenticati (priorità)
- **SharedPreferences** come fallback locale e modalità offline
- Sincronizzazione automatica tra dispositivi
- Isolamento dati per utente (privacy garantita)

### Struttura Dati Firestore
```
users/{userId}/
  ├── persone/{personaId}
  ├── medicinali/{medicinaleId}
  ├── malattie/{malattiaId}
  │   ├── id, nome, dataInizio, dataFine
  │   ├── descrizioni: [{testo, data}]
  │   ├── terapie: [{testo, data}]
  │   ├── misurazioni: [{ora, valore}]
  │   └── somministrazioni: [{ora, medicinaleId}]
  ├── reminders/{reminderId}
  │   ├── medicineName, scheduledTime, isCompleted
  │   ├── relatedType, relatedId (malattia)
  │   └── notes
  └── therapyRules/{ruleId}
      ├── name, type, action, pattern, enabled
      └── customMessage
```

### Localizzazione Italiana
- Date formattate con `DateFormat` locale 'it'
- Calendario con nomi mesi/giorni in italiano
- DatePicker con supporto MaterialLocalizations
- Interfaccia completamente localizzata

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

## � Documentazione Aggiuntiva

- [GUIDA_REGOLE_TERAPIA.md](GUIDA_REGOLE_TERAPIA.md) - Tutorial completo sistema regole
- [FIREBASE_SETUP.md](FIREBASE_SETUP.md) - Configurazione Firebase passo-passo

## 🆕 Changelog

### v1.2.0 (Dicembre 2025) - CURRENT
- 🎨 **Grafico Febbre Intelligente**: Legenda colorata con antipiretici e antibiotici
- 📍 **Marker Somministrazioni**: Pallini colorati sul grafico per segnare l'assunzione medicine
- 🏥 **Categorizzazione Medicinali**: 7 categorie predefinite (Antipiretico, Antibiotico, etc.)
- 🔗 **Correlazione Visuale**: Facile visualizzazione relazione febbre-farmaco
- 📊 **Filtraggio Intelligente**: Mostra solo categorie rilevanti nel grafico
- 🎯 **Mapping Temporale**: Associazione automatica somministrazioni a temperature

### v1.1.0 (Dicembre 2025)
- ✨ **Sistema Regole Terapia**: 11 regole predefinite + creazione personalizzata
- ⏰ **Reminder Automatici**: Generazione automatica da testo terapia
- 📅 **Calendario Reminder**: Vista organizzata Oggi/Prossimi/Calendario
- 🎯 **Parsing Intelligente**: Riconoscimento dosaggio, frequenza, durata
- ⚕️ **Terminazione Malattie**: Imposta data fine con DatePicker
- 🇮🇹 **Localizzazione Italiana**: Date, calendario e UI completamente in italiano
- 🔧 **Impostazioni Avanzate**: Accesso gestione regole da menu impostazioni

### v1.0.0 (Novembre 2025)
- 🚀 Rilascio iniziale
- 👥 Gestione persone, medicinali, malattie
- 📊 Grafici temperatura con FL Chart
- 🔐 Autenticazione Firebase
- ☁️ Sync Cloud Firestore

## �👨‍💻 Autore

**srossi-eng** - [GitHub](https://github.com/srossi-eng)
