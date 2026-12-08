-- =====================================================================
-- NIS2 Asset Tracker - schema PostgreSQL (versione rivista)
-- =====================================================================

-- Livelli di criticità ammessi, riutilizzati da service, asset e asset_history
CREATE DOMAIN criticality AS VARCHAR(20)
    CHECK (VALUE IN ('Bassa', 'Media', 'Alta', 'Critica'));

CREATE TABLE organization (
    org_id     SERIAL PRIMARY KEY,
    name       VARCHAR(255) NOT NULL,
    tax_code   VARCHAR(50) UNIQUE,
    sector     VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE contact (
    contact_id SERIAL PRIMARY KEY,
    org_id     INT NOT NULL REFERENCES organization(org_id),
    full_name  VARCHAR(255) NOT NULL,
    role_name  VARCHAR(100),
    email      VARCHAR(255) UNIQUE,
    phone      VARCHAR(50),
    -- consente agli asset di verificare che il responsabile sia della stessa organizzazione
    UNIQUE (contact_id, org_id)
);

CREATE TABLE service (
    service_id        SERIAL PRIMARY KEY,
    org_id            INT NOT NULL REFERENCES organization(org_id),
    service_name      VARCHAR(255) NOT NULL,
    criticality_level criticality,
    description       TEXT,
    -- consente agli asset di verificare che il servizio sia della stessa organizzazione
    UNIQUE (service_id, org_id)
);

CREATE TABLE asset (
    asset_id          SERIAL PRIMARY KEY,
    org_id            INT NOT NULL REFERENCES organization(org_id),
    service_id        INT,
    asset_name        VARCHAR(255) NOT NULL,
    asset_type        VARCHAR(100),
    criticality_level criticality,
    owner_contact_id  INT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- servizio e responsabile devono appartenere alla stessa organizzazione dell'asset
    FOREIGN KEY (service_id, org_id)       REFERENCES service(service_id, org_id),
    FOREIGN KEY (owner_contact_id, org_id) REFERENCES contact(contact_id, org_id)
);

CREATE TABLE third_party (
    third_party_id   SERIAL PRIMARY KEY,
    company_name     VARCHAR(255) NOT NULL,
    service_provided TEXT,
    contact_email    VARCHAR(255)
);

CREATE TABLE asset_dependency (
    dependency_id   SERIAL PRIMARY KEY,
    asset_id        INT NOT NULL REFERENCES asset(asset_id),
    third_party_id  INT NOT NULL REFERENCES third_party(third_party_id),
    dependency_type VARCHAR(100),
    notes           TEXT,
    UNIQUE (asset_id, third_party_id)
);

CREATE TABLE responsibility (
    responsibility_id   SERIAL PRIMARY KEY,
    asset_id            INT NOT NULL REFERENCES asset(asset_id),
    contact_id          INT NOT NULL REFERENCES contact(contact_id),
    responsibility_type VARCHAR(100) NOT NULL,
    UNIQUE (asset_id, contact_id, responsibility_type)
);

CREATE TABLE asset_history (
    history_id      SERIAL PRIMARY KEY,
    asset_id        INT NOT NULL REFERENCES asset(asset_id),
    old_criticality criticality,
    new_criticality criticality,
    changed_by      TEXT NOT NULL DEFAULT current_user,
    changed_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indici sulle chiavi esterne (PostgreSQL non li crea automaticamente).
-- asset_dependency(asset_id) e responsibility(asset_id) sono già coperti
-- dagli indici creati dai rispettivi vincoli UNIQUE.
CREATE INDEX idx_contact_org          ON contact(org_id);
CREATE INDEX idx_service_org          ON service(org_id);
CREATE INDEX idx_asset_org            ON asset(org_id);
CREATE INDEX idx_asset_service        ON asset(service_id);
CREATE INDEX idx_asset_owner          ON asset(owner_contact_id);
CREATE INDEX idx_dependency_third     ON asset_dependency(third_party_id);
CREATE INDEX idx_responsibility_cont  ON responsibility(contact_id);
CREATE INDEX idx_history_asset        ON asset_history(asset_id);

-- Registrazione automatica delle variazioni di criticità
CREATE OR REPLACE FUNCTION track_asset_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.criticality_level IS DISTINCT FROM NEW.criticality_level THEN
        INSERT INTO asset_history (asset_id, old_criticality, new_criticality)
        VALUES (NEW.asset_id, OLD.criticality_level, NEW.criticality_level);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Il trigger si attiva solo quando l'UPDATE riguarda la colonna criticality_level
CREATE TRIGGER trg_asset_changes
AFTER UPDATE OF criticality_level ON asset
FOR EACH ROW
EXECUTE FUNCTION track_asset_changes();

-- Vista di esportazione: una riga per ogni coppia asset-fornitore.
-- Un asset con più dipendenze compare quindi su più righe (stesso asset_id).
CREATE VIEW acn_export AS
SELECT
    a.asset_id,
    o.name AS organization,
    s.service_name,
    a.asset_name,
    a.asset_type,
    a.criticality_level,
    t.company_name AS third_party,
    c.full_name AS owner_name,
    c.email
FROM asset a
JOIN organization o          ON a.org_id = o.org_id
LEFT JOIN service s          ON a.service_id = s.service_id
LEFT JOIN contact c          ON a.owner_contact_id = c.contact_id
LEFT JOIN asset_dependency d ON a.asset_id = d.asset_id
LEFT JOIN third_party t      ON d.third_party_id = t.third_party_id;
