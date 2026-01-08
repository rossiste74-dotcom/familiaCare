# Funzionalità Crescita

## Descrizione
Questa funzionalità permette di monitorare la crescita delle persone registrate nell'app tramite misurazioni di peso e altezza nel tempo.

## Caratteristiche

### 1. Gestione Misurazioni
- **Aggiungi misurazione**: Inserisci peso (kg) e/o altezza (cm) con data
- **Visualizza storico**: Vedi tutte le misurazioni in formato tabella
- **Elimina misurazione**: Rimuovi misurazioni errate o obsolete

### 2. Grafici di Crescita
Se sono presenti 2 o più misurazioni, vengono generati automaticamente:
- **Grafico peso**: Evoluzione del peso nel tempo
- **Grafico altezza**: Evoluzione dell'altezza nel tempo
- **Statistiche**: Prima misurazione, ultima misurazione, variazione totale

### 3. Calcolo Percentili (per minori di 18 anni)
Per i minori viene calcolato automaticamente il percentile secondo le curve OMS:
- **Percentile peso**: Confronto con la popolazione di riferimento
- **Percentile altezza**: Posizionamento rispetto agli standard di crescita
- **Descrizione qualitativa**: Interpretazione del percentile (sotto/nella/sopra la media)

#### Tabelle Percentili OMS
Il sistema utilizza tabelle semplificate basate sugli standard WHO per:
- Bambini 0-18 anni (0-216 mesi)
- Percentili: 3°, 15°, 50°, 85°, 97°
- Interpolazione lineare per valori intermedi
- Supporto per entrambi i sessi (con modalità neutra che fa la media)

## Struttura File

### Modelli
- **`lib/models/misurazione_crescita.dart`**: Modello dati per peso/altezza
- **`lib/models/persona.dart`**: Aggiornato con lista misurazioni

### Servizi
- **`lib/services/database_service.dart`**: Gestione CRUD misurazioni (SharedPreferences)
- **`lib/services/firebase_database_service.dart`**: Gestione CRUD misurazioni (Firebase)
- **`lib/services/percentile_service.dart`**: Calcolo percentili OMS

### Widget
- **`lib/widgets/aggiungi_misurazione_dialog.dart`**: Dialog per inserimento dati
- **`lib/widgets/grafico_crescita_widget.dart`**: Visualizzazione grafici con fl_chart

### Schermate
- **`lib/screens/persona_detail_screen.dart`**: Integrazione completa nella schermata dettaglio persona

## Come Usare

1. **Accedi al dettaglio di una persona**
   - Dalla lista persone, tocca su una persona

2. **Aggiungi una misurazione**
   - Nella sezione "Crescita", tocca "Aggiungi"
   - Inserisci la data (default: oggi)
   - Inserisci peso e/o altezza (almeno uno obbligatorio)
   - Tocca "Salva"

3. **Visualizza i grafici**
   - Con 2+ misurazioni appaiono automaticamente i grafici
   - Per minori (<18 anni) viene mostrato anche il percentile

4. **Elimina una misurazione**
   - Nella tabella delle misurazioni, tocca l'icona del cestino
   - Conferma l'eliminazione

## Dipendenze Utilizzate
- **fl_chart**: ^1.1.1 - Libreria per grafici interattivi
- **intl**: ^0.20.2 - Formattazione date

## Note Tecniche

### Persistenza Dati
- Le misurazioni sono salvate come lista all'interno dell'oggetto Persona
- Supporto completo sia per SharedPreferences che Firebase

### Calcolo Età in Mesi
Il calcolo dell'età per i percentili considera:
- Anni completi * 12 + mesi
- Aggiustamento se il giorno della misurazione precede il giorno di nascita

### Limitazioni Percentili
- Disponibili solo per età 0-18 anni (0-216 mesi)
- Basati su tabelle semplificate OMS (non coprono tutte le età mensili)
- Trova automaticamente l'età più vicina nella tabella per il calcolo

## Future Implementazioni Possibili
- [ ] Aggiungere campo "sesso" al modello Persona per percentili più precisi
- [ ] Esportazione dati crescita in PDF/Excel
- [ ] Confronto crescita tra più persone
- [ ] Notifiche per ricordare di registrare misurazioni periodiche
- [ ] Curve percentili visualizzate sul grafico
- [ ] BMI (Indice di Massa Corporea) con interpretazione
