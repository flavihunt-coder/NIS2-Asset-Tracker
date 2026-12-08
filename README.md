# NIS2 Asset Tracker

Database relazionale PostgreSQL per censire asset, servizi, referenti e fornitori esterni di un'organizzazione, a supporto della gestione del rischio informatico prevista dalla direttiva NIS2 (D.Lgs. 138/2024).

Progetto sviluppato come project work universitario da **Flavio Nuncibello**.

> Il database è uno strumento di supporto: organizza le informazioni utili alla gestione del rischio, ma non garantisce da solo la conformità alla normativa NIS2.

## Funzionalità

- **Inventario degli asset**, collegati all'organizzazione, al servizio che supportano e al loro responsabile.
- **Classificazione della criticità** con valori controllati: `Bassa`, `Media`, `Alta`, `Critica`.
- **Mappatura della catena di fornitura**: dipendenze tra asset e fornitori esterni (terze parti).
- **Responsabilità** dei contatti sugli asset, con il tipo di ruolo ricoperto.
- **Storico automatico** delle variazioni di criticità, tramite funzione PL/pgSQL e trigger.
- **Vista di esportazione** (`acn_export`) che riunisce in un'unica interrogazione organizzazioni, servizi, asset, responsabili e fornitori.

## Struttura della repository

```
├── nis2_asset_tracker.sql      # script di creazione del database
├── docs/
│   └── diagramma_ER_NIS2.png   # diagramma Entità-Relazione
└── README.md
```

## Modello dei dati

![Diagramma E-R](docs/diagramma_ER_NIS2.png)

| Tabella | Contenuto |
|---|---|
| `organization` | Organizzazioni (nome, codice fiscale univoco, settore) |
| `contact` | Referenti di ogni organizzazione (e-mail univoca) |
| `service` | Servizi erogati, con livello di criticità |
| `asset` | Risorse informatiche, con servizio, responsabile e criticità |
| `third_party` | Fornitori esterni |
| `asset_dependency` | Dipendenze asset → fornitore (molti-a-molti) |
| `responsibility` | Responsabilità dei contatti sugli asset (molti-a-molti) |
| `asset_history` | Storico delle variazioni di criticità |

### Vincoli di integrità

- `org_id` obbligatorio per contatti, servizi e asset.
- Un asset può essere collegato solo a servizi e responsabili **della stessa organizzazione**, grazie a chiavi esterne composte.
- Il dominio `criticality` accetta solo i quattro livelli previsti.
- Vincoli `UNIQUE` che impediscono dipendenze e responsabilità duplicate.
- Indici su tutte le chiavi esterne.

## Requisiti

- PostgreSQL 11 o successivo (testato su PostgreSQL 16)
- Client `psql`, oppure uno strumento grafico come pgAdmin o DBeaver

## Installazione

```bash
# 1. Clona la repository
git clone https://github.com/flavihunt-coder/NIS2-Asset-Tracker.git
cd NIS2-Asset-Tracker

# 2. Crea il database
createdb nis2

# 3. Crea tabelle, vincoli, indici, trigger e vista
psql -d nis2 -f nis2_asset_tracker.sql
```

Con pgAdmin basta aprire il Query Tool sul database ed eseguire il contenuto di `nis2_asset_tracker.sql`.

## Esempio di utilizzo

```sql
-- Dati di esempio
INSERT INTO organization (name, tax_code, sector)
VALUES ('Banca Esempio S.p.A.', '01234567890', 'Bancario');

INSERT INTO contact (org_id, full_name, role_name, email)
VALUES (1, 'Mario Rossi', 'CISO', 'mario.rossi@example.com');

INSERT INTO service (org_id, service_name, criticality_level, description)
VALUES (1, 'Home banking', 'Critica', 'Servizio online per i clienti');

INSERT INTO asset (org_id, service_id, asset_name, asset_type, criticality_level, owner_contact_id)
VALUES (1, 1, 'srv-web-01', 'Server', 'Alta', 1);

INSERT INTO third_party (company_name, service_provided)
VALUES ('Cloud Provider S.r.l.', 'Hosting IaaS');

INSERT INTO asset_dependency (asset_id, third_party_id, dependency_type)
VALUES (1, 1, 'Hosting');

-- Una variazione di criticità viene registrata automaticamente nello storico
UPDATE asset SET criticality_level = 'Critica' WHERE asset_id = 1;

SELECT asset_id, old_criticality, new_criticality, changed_by, changed_at
FROM asset_history;

-- Vista di esportazione
SELECT * FROM acn_export;
```

La vista `acn_export` restituisce una riga per ogni coppia asset-fornitore: un asset che dipende da più fornitori compare su più righe, con lo stesso `asset_id`.

### Esempi di dati rifiutati dai vincoli

```sql
-- Livello di criticità non ammesso
INSERT INTO asset (org_id, asset_name, criticality_level) VALUES (1, 'test', 'alta');

-- Asset senza organizzazione
INSERT INTO asset (asset_name) VALUES ('test');

-- Dipendenza duplicata
INSERT INTO asset_dependency (asset_id, third_party_id) VALUES (1, 1);
```

## Limiti noti e sviluppi futuri

- Non è presente un sistema di autenticazione e autorizzazione per ruoli. È prevista l'introduzione di ruoli PostgreSQL basati sul principio del minimo privilegio, eventualmente con Row-Level Security.
- Lo storico registra solo le variazioni di criticità, non è un sistema di audit completo.
- I dati sensibili (e-mail, telefoni) non sono cifrati.
- Tipologie di asset e di responsabilità sono ancora a testo libero.
- Backup, ripristino e monitoraggio sono demandati alla gestione dell'infrastruttura.

## Autore

Flavio Nuncibello, project work "NIS2 Asset Tracker".
