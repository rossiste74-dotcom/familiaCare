# GitHub Actions - Build Android APK

Questo progetto include un workflow GitHub Actions che compila automaticamente l'APK Android.

## Come funziona

Il workflow viene eseguito automaticamente quando:
- Fai push sul branch `main` o `master`
- Crei una Pull Request
- Lo avvii manualmente dalla tab "Actions" su GitHub

## Passi per ottenere l'APK

### 1. Pusha il codice su GitHub

```bash
git add .
git commit -m "Aggiunto GitHub Actions workflow"
git push origin main
```

### 2. Verifica il build

1. Vai su GitHub nel tuo repository
2. Clicca sulla tab **Actions**
3. Vedrai il workflow "Build Android APK" in esecuzione
4. Aspetta che completi (circa 5-10 minuti)

### 3. Scarica l'APK

Una volta completato il build:
1. Clicca sul workflow completato
2. Scorri in basso fino alla sezione **Artifacts**
3. Scarica l'APK che preferisci:
   - **app-release**: APK universale (più grande, funziona su tutti i dispositivi)
   - **app-arm64-v8a-release**: Per dispositivi moderni (più piccolo)
   - **app-armeabi-v7a-release**: Per dispositivi più vecchi
   - **app-x86_64-release**: Per emulatori/tablet Intel

## Avviare il build manualmente

1. Vai su GitHub → Actions
2. Seleziona "Build Android APK" a sinistra
3. Clicca "Run workflow" → "Run workflow"
4. Aspetta il completamento
5. Scarica l'artifact

## Tipi di APK prodotti

- **APK Universale** (~40-50 MB): funziona su tutte le architetture
- **APK Split** (~15-20 MB ciascuno): ottimizzati per architettura specifica

## Note

- Il build viene fatto con chiavi di debug (non adatto per Play Store)
- Per pubblicare su Play Store, serve configurare le chiavi di firma
- L'APK può essere installato direttamente su qualsiasi dispositivo Android

## Installazione dell'APK

1. Scarica l'APK sul telefono
2. Vai in Impostazioni → Sicurezza → Consenti installazione da origini sconosciute
3. Apri l'APK scaricato
4. Clicca "Installa"

## Configurare chiavi di firma per Play Store

Se vuoi pubblicare su Play Store, dovrai:
1. Generare una keystore
2. Aggiungere i secrets su GitHub
3. Modificare il workflow per usare le chiavi di firma

Vedi: https://docs.flutter.dev/deployment/android#signing-the-app
