# NIS2-Asset-Tracker
# NIS2 Asset Tracker

## Descrizione del progetto

NIS2 Asset Tracker è un progetto di database relazionale sviluppato con PostgreSQL, finalizzato alla gestione e al monitoraggio degli asset informatici di un'organizzazione, con particolare attenzione agli aspetti legati alla sicurezza informatica e alla gestione delle dipendenze da fornitori esterni.

Il progetto nasce con l'obiettivo di centralizzare le informazioni relative alle organizzazioni, ai servizi, agli asset, ai contatti responsabili e alle terze parti, facilitando la consultazione e l'organizzazione dei dati.

## Obiettivi del progetto

- Organizzare e centralizzare le informazioni sugli asset informatici.
- Classificare gli asset in base al livello di criticità.
- Collegare gli asset ai servizi e ai relativi responsabili.
- Individuare e gestire le dipendenze dai fornitori esterni.
- Tracciare le modifiche del livello di criticità degli asset.
- Predisporre una struttura dati utile a supportare le attività di gestione del rischio informatico.

## Tecnologie utilizzate

- **PostgreSQL:** sistema di gestione del database relazionale.
- **SQL:** linguaggio utilizzato per la definizione delle tabelle, delle relazioni e delle funzionalità del database.
- **GitHub:** piattaforma utilizzata per la condivisione e la consultazione del codice sorgente.

## Struttura del database

Il database comprende strutture dedicate alla gestione di:

- Organizzazioni.
- Contatti e responsabili.
- Servizi.
- Asset informatici.
- Fornitori e soggetti terzi.
- Dipendenze tra asset e terze parti.
- Storico delle modifiche.

Le relazioni tra le tabelle consentono di rappresentare i collegamenti tra le diverse componenti dell'organizzazione.

## Funzionalità implementate

Il progetto comprende:

- Creazione delle tabelle e definizione delle relazioni.
- Utilizzo di chiavi primarie e chiavi esterne.
- Presenza di indici per supportare le operazioni di ricerca.
- Funzione SQL `track_asset_changes` per la registrazione delle variazioni del livello di criticità degli asset.
- Trigger per automatizzare la registrazione delle modifiche.
- Vista `acn_export` per organizzare i dati destinati all'esportazione.

## Profili utente

Il progetto individua quattro profili target:

- Amministratore tecnico.
- Responsabile del servizio.
- Addetto alla sicurezza informatica.
- Revisore o auditor.

Tali profili rappresentano i ruoli previsti nella progettazione. Nella versione attuale non è ancora implementato un sistema applicativo completo di autenticazione e autorizzazione differenziata per ruolo.

## Installazione e utilizzo

Per utilizzare il database:

1. Installare e avviare PostgreSQL.
2. Creare un nuovo database.
3. Aprire il file `NIS2 Asset Tracker.sql` presente nel repository.
4. Eseguire lo script SQL nell'ambiente PostgreSQL utilizzato.

Lo script contiene le istruzioni per creare le strutture e le funzionalità previste dal progetto.

## Limiti e sviluppi futuri

La versione attuale costituisce una base per la gestione strutturata delle informazioni relative agli asset.

Tra i possibili sviluppi futuri sono previsti:

- Implementazione di un sistema completo di autenticazione e autorizzazione.
- Gestione granulare dei ruoli e dei relativi privilegi.
- Introduzione di ulteriori controlli di integrità dei dati.
- Ampliamento delle funzionalità di audit.
- Introduzione di meccanismi di cifratura e protezione delle informazioni.
- Predisposizione di procedure di backup e ripristino.
- Realizzazione di dashboard e report per il monitoraggio degli asset.

## Repository

Il codice sorgente del progetto è disponibile al seguente indirizzo:

https://github.com/flavihunt-coder/NIS2-Asset-Tracker

---

**NIS2 Asset Tracker – Progetto universitario**

Database relazionale per la gestione degli asset e il supporto alle attività di sicurezza informatica.
