# Configurazione Firebase per FamiliaApp

## Passo 1: Creare un progetto Firebase

1. Vai su [Firebase Console](https://console.firebase.google.com/)
2. Clicca su "Aggiungi progetto"
3. Nome progetto: `familiaapp` (o quello che preferisci)
4. Disabilita Google Analytics (opzionale)
5. Clicca "Crea progetto"

## Passo 2: Configurare l'app Web

1. Nella console Firebase, clicca sull'icona Web `</>`
2. Nome app: `FamiliaApp Web`
3. Spunta "Configura anche Firebase Hosting"
4. Clicca "Registra app"
5. **COPIA le credenziali** che ti mostra (le userai dopo)

## Passo 3: Abilitare servizi Firebase

### Firestore Database
1. Nel menu laterale, clicca "Firestore Database"
2. Clicca "Crea database"
3. Modalità: **Produzione**
4. Posizione: `europe-west` (più vicino all'Italia)
5. Clicca "Abilita"

### Authentication
1. Nel menu laterale, clicca "Authentication"
2. Clicca "Inizia"
3. Metodi di accesso > Email/Password
4. Abilita "Email/Password"
5. Salva

## Passo 4: Configurare regole di sicurezza Firestore

1. Vai su Firestore Database > Regole
2. Sostituisci con queste regole:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Gli utenti possono leggere e scrivere solo i propri dati
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

3. Clicca "Pubblica"

## Passo 5: Creare file firebase_options.dart

1. Installa FlutterFire CLI:
```bash
dart pub global activate flutterfire_cli
```

2. Configura Firebase nel progetto:
```bash
flutterfire configure
```

3. Seleziona il progetto Firebase creato
4. Seleziona le piattaforme: **Web**

Questo creerà automaticamente il file `lib/firebase_options.dart`

## Passo 6: Avvia l'app

```bash
flutter run -d chrome
```

## Struttura dati Firestore

```
users/
  {userId}/
    persone/
      {personaId}
        - nome: string
        - dataNascita: string
    medicinali/
      {medicinaleId}
        - nome: string
        - descrizione: string
        - frequenza: string
    malattie/
      {malattiaId}
        - nome: string
        - dataInizio: string
        - dataFine: string
        - personaId: string
        - misurazioni: array
        - somministrazioni: array
```

## Note di sicurezza

- Le password sono criptate da Firebase
- Ogni utente vede solo i propri dati
- Connessione sempre HTTPS
- Token di sessione scade dopo 1 ora
