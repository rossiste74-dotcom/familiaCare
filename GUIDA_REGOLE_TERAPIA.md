# Guida alle Regole di Terapia

## Cosa sono le Regole di Terapia?

Le regole di terapia sono pattern intelligenti che analizzano automaticamente il testo delle terapie inserite nell'app. Quando scrivi una terapia come "Tachipirina 500mg ogni 6 ore per 3 giorni", il sistema:

1. **Analizza** il testo usando le regole attive
2. **Estrae** informazioni (dosaggio, frequenza, durata)
3. **Genera** automaticamente reminder programmati
4. **Fornisce** suggerimenti e avvisi

## Come Accedere alle Regole

1. Apri l'app FamiliaApp
2. Vai in **Impostazioni** (ultima icona in basso)
3. Tocca la card **"Regole Terapia"**

## Tipi di Regole Disponibili

### 📊 Dosaggio
Riconosce la quantità di farmaco da assumere.
- **Esempio pattern**: `\d+\s*mg|\d+\s*ml|\d+\s*compresse`
- **Riconosce**: "500mg", "2 compresse", "5ml"

### ⏰ Frequenza
Identifica ogni quanto tempo assumere il farmaco.
- **Esempio pattern**: `ogni\s+\d+\s+ore|(\d+)\s+volte?\s+al\s+giorno`
- **Riconosce**: "ogni 6 ore", "3 volte al giorno"

### 📅 Durata
Determina per quanto tempo continuare la terapia.
- **Esempio pattern**: `per\s+\d+\s+giorni|per\s+\d+\s+settimane`
- **Riconosce**: "per 3 giorni", "per 2 settimane"

### 🕐 Orario
Specifica orari precisi di assunzione.
- **Esempio pattern**: `(alle|ore)\s+\d{1,2}:\d{2}|(mattina|sera|pranzo)`
- **Riconosce**: "alle 08:00", "mattina e sera"

### ⚠️ Interazione
Rileva incompatibilità o avvertenze.
- **Esempio pattern**: `non assumere con|evitare|controindicato`
- **Riconosce**: "non assumere con alcol", "evitare latticini"

### 🔴 Dose Massima
Identifica limiti di dosaggio giornaliero.
- **Esempio pattern**: `max\s+\d+|non superare|massimo`
- **Riconosce**: "max 4 dosi al giorno", "non superare 3g"

## Azioni delle Regole

Ogni regola può avere una delle seguenti azioni:

- **⏰ Reminder**: Crea promemoria automatici
- **⚠️ Alert**: Mostra un avviso all'utente
- **💡 Suggestion**: Fornisce un suggerimento
- **🚫 Block**: Blocca l'inserimento (per dosi pericolose)
- **📊 Track**: Traccia l'informazione per statistiche

## Come Creare una Nuova Regola

### Passo 1: Apri la Schermata Regole
Impostazioni → Regole Terapia → Pulsante **"+"** in basso a destra

### Passo 2: Compila il Form

**Nome della Regola**
- Breve e descrittivo
- Esempio: "Riconosci ogni X ore"

**Tipo di Regola**
- Seleziona dal menu a tendina
- Scegli in base a cosa vuoi riconoscere

**Pattern (Regex)**
- Espressione regolare che identifica il testo
- Vedi esempi sotto per pattern comuni

**Azione**
- Cosa deve fare l'app quando trova questo pattern
- Per reminder automatici, scegli "Reminder"

**Messaggio Personalizzato** (opzionale)
- Testo da mostrare quando la regola si attiva
- Esempio: "Ricorda di assumere a stomaco pieno"

### Passo 3: Salva e Testa
- Tocca "Aggiungi"
- Vai in una malattia e prova a scrivere una terapia
- Verifica che la regola funzioni

## Pattern Regex - Esempi Pratici

### Riconoscere Dosaggi in mg
```regex
\d+\s*mg
```
✅ Riconosce: "500mg", "250 mg", "1000mg"

### Riconoscere "ogni X ore"
```regex
ogni\s+(\d+)\s+ore
```
✅ Riconosce: "ogni 6 ore", "ogni 8 ore"
📊 Cattura il numero: gruppo 1

### Riconoscere "X volte al giorno"
```regex
(\d+)\s+volt[ea]\s+al\s+giorno
```
✅ Riconosce: "3 volte al giorno", "2 volta al giorno"
📊 Cattura il numero: gruppo 1

### Riconoscere Durata in Giorni
```regex
per\s+(\d+)\s+giorni?
```
✅ Riconosce: "per 3 giorni", "per 1 giorno"
📊 Cattura il numero: gruppo 1

### Riconoscere Orari Specifici
```regex
(alle|ore)\s+(\d{1,2}):(\d{2})
```
✅ Riconosce: "alle 08:00", "ore 14:30"
📊 Cattura ore (gruppo 2) e minuti (gruppo 3)

### Riconoscere Momenti della Giornata
```regex
(mattina|pomeriggio|sera|notte|pranzo|cena)
```
✅ Riconosce: "mattina", "dopo pranzo", "prima di cena"

### Riconoscere "prima/dopo i pasti"
```regex
(prima|dopo)\s+(i\s+)?pasti?
```
✅ Riconosce: "prima dei pasti", "dopo pasto"

### Riconoscere Dosi Massime
```regex
(max|massimo|non\s+superare)\s+(\d+)
```
✅ Riconosce: "max 4", "massimo 3", "non superare 2"
📊 Cattura il numero: gruppo 2

## Esempi di Regole Complete

### Regola 1: Frequenza Oraria
- **Nome**: Ogni X ore
- **Tipo**: Frequenza
- **Pattern**: `ogni\s+(\d+)\s+ore`
- **Azione**: Reminder
- **Messaggio**: _(vuoto)_

### Regola 2: Durata Terapia
- **Nome**: Per X giorni
- **Tipo**: Durata
- **Pattern**: `per\s+(\d+)\s+giorni?`
- **Azione**: Reminder
- **Messaggio**: _(vuoto)_

### Regola 3: Avviso Stomaco Pieno
- **Nome**: A stomaco pieno
- **Tipo**: Orario
- **Pattern**: `(a\s+)?stomaco\s+pieno|dopo\s+(i\s+)?pasti?`
- **Azione**: Suggestion
- **Messaggio**: "💡 Assumere durante o dopo i pasti"

### Regola 4: Dose Massima Giornaliera
- **Nome**: Limite dosi giornaliere
- **Tipo**: Dose Massima
- **Pattern**: `max\s+(\d+)\s+(dosi|compresse)?\s*al\s+giorno`
- **Azione**: Alert
- **Messaggio**: "⚠️ Attenzione a non superare il limite giornaliero"

## Come Funziona la Generazione Automatica di Reminder

Quando scrivi una terapia, il sistema:

1. **Analizza** il testo con tutte le regole attive
2. **Estrae**:
   - Nome medicinale (prima parola)
   - Intervallo ore (da pattern "ogni X ore")
   - Numero dosi giornaliere (da pattern "X volte al giorno")
   - Durata totale (da pattern "per X giorni")

3. **Calcola** gli orari:
   - Se hai "ogni 6 ore" → 4 reminder al giorno (00:00, 06:00, 12:00, 18:00)
   - Se hai "3 volte al giorno" → 3 reminder (08:00, 14:00, 20:00)

4. **Crea** i reminder:
   - Per ogni giorno della durata
   - Con gli orari calcolati
   - Collegati alla malattia attuale

### Esempio Completo

**Testo inserito:**
```
Tachipirina 500mg ogni 6 ore per 3 giorni
```

**Cosa riconosce:**
- ✅ Nome: "Tachipirina"
- ✅ Dosaggio: "500mg"
- ✅ Frequenza: "ogni 6 ore" → 4 dosi/giorno
- ✅ Durata: "per 3 giorni"

**Reminder creati:**
- 12 reminder totali (4/giorno × 3 giorni)
- Orari: 00:00, 06:00, 12:00, 18:00
- Date: oggi, domani, dopodomani

## Gestire le Regole Esistenti

### Modificare una Regola
1. Tocca la regola da modificare
2. Modifica i campi necessari
3. Tocca "Salva"

### Disabilitare una Regola
- Usa l'interruttore a destra della regola
- Regole disabilitate non vengono usate nell'analisi
- Puoi riattivarle in qualsiasi momento

### Eliminare una Regola
1. Tocca la regola
2. Tocca il pulsante "Elimina" in rosso
3. Conferma l'eliminazione

### Ripristinare Regole Predefinite
1. Tocca il pulsante "↻" in alto a destra
2. Conferma il ripristino
3. Le 11 regole di default verranno ricaricate

## Consigli per Creare Regole Efficaci

### ✅ DO - Buone Pratiche

1. **Usa pattern semplici**: Inizia con pattern base e perfezionali
2. **Testa subito**: Scrivi una terapia di prova dopo ogni regola
3. **Usa i gruppi**: `(\d+)` cattura i numeri per usarli nei calcoli
4. **Case-insensitive**: Il sistema ignora maiuscole/minuscole
5. **Messaggi chiari**: Scrivi messaggi che l'utente capisce subito

### ❌ DON'T - Errori Comuni

1. **Pattern troppo complessi**: Inizia semplice, migliora dopo
2. **Overlapping**: Evita regole che si sovrappongono
3. **Troppo specifici**: "Tachipirina 500mg" è troppo specifico
4. **Troppo generici**: `\d+` cattura qualsiasi numero
5. **Dimenticare i gruppi**: Servono per estrarre i valori

## Debug e Risoluzione Problemi

### I Reminder Non Vengono Creati

**Controlla:**
1. ✅ La regola è **abilitata** (interruttore verde)
2. ✅ Il pattern **corrisponde** al testo inserito
3. ✅ Hai usato i **gruppi** `(\d+)` per catturare i numeri
4. ✅ Il tipo di regola è **corretto** (Frequenza/Durata)

**Verifica nel log:**
- Cerca messaggi `📅 Creazione reminder per:` nella console
- Controlla quanti schedules sono stati trovati

### La Regola Non Viene Riconosciuta

**Problemi comuni:**
1. **Spazi extra**: `\s+` gestisce spazi multipli
2. **Plurali**: Usa `giorni?` per "giorno" e "giorni"
3. **Accenti**: Scrivi esattamente come nel testo
4. **Caratteri speciali**: Usa `\` prima di `.()[]{}+*?`

### Testare un Pattern

Puoi usare siti come [regex101.com](https://regex101.com) per testare i pattern:
1. Incolla il pattern
2. Incolla testi di esempio
3. Verifica le corrispondenze
4. Controlla i gruppi catturati

## Regole Predefinite (11 Default)

L'app include queste regole di default:

1. **Dosaggio mg/ml** - Pattern: `\d+\s*(mg|ml)`
2. **Dosaggio compresse** - Pattern: `\d+\s*compresse?`
3. **Ogni X ore** - Pattern: `ogni\s+(\d+)\s+ore`
4. **X volte al giorno** - Pattern: `(\d+)\s+volt[ea]\s+al\s+giorno`
5. **Per X giorni** - Pattern: `per\s+(\d+)\s+giorni?`
6. **Per X settimane** - Pattern: `per\s+(\d+)\s+settimane?`
7. **Prima/dopo pasti** - Pattern: `(prima|dopo)\s+(i\s+)?pasti?`
8. **A stomaco pieno/vuoto** - Pattern: `(a\s+)?stomaco\s+(pieno|vuoto)`
9. **Orari specifici** - Pattern: `(alle|ore)\s+\d{1,2}:\d{2}`
10. **Dose massima** - Pattern: `max\s+\d+|non\s+superare`
11. **Evitare con** - Pattern: `evitare\s+con|non\s+assumere\s+con`

## Esempi di Terapie Riconosciute

```
✅ Tachipirina 500mg ogni 6 ore per 3 giorni
✅ Antibiotico 2 compresse 3 volte al giorno per 1 settimana
✅ Sciroppo 5ml ogni 8 ore prima dei pasti per 5 giorni
✅ Aspirina 1 compressa la sera per 7 giorni max 1 al giorno
✅ Cortisone 25mg alle 08:00 a stomaco pieno per 2 settimane
```

## Supporto

Per problemi o domande:
- Verifica questa guida per soluzioni comuni
- Controlla i log nella console per debug
- Prova a ripristinare le regole predefinite
- Testa i pattern su regex101.com prima di inserirli

---

**Versione**: 1.0  
**Ultimo aggiornamento**: Dicembre 2025
