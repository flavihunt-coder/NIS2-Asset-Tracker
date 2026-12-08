 
CREATE TABLE organization (
    org_id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    tax_code VARCHAR(50) UNIQUE,
    sector VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE contact (
    contact_id SERIAL PRIMARY KEY,
    org_id INT REFERENCES organization(org_id),
    full_name VARCHAR(255) NOT NULL,
    role_name VARCHAR(100),
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(50)
);

CREATE TABLE service (
    service_id SERIAL PRIMARY KEY,
    org_id INT REFERENCES organization(org_id),
    service_name VARCHAR(255) NOT NULL,
    criticality_level VARCHAR(50),
    description TEXT
);

CREATE TABLE asset (
    asset_id SERIAL PRIMARY KEY,
    org_id INT REFERENCES organization(org_id),
    service_id INT REFERENCES service(service_id),
    asset_name VARCHAR(255) NOT NULL,
    asset_type VARCHAR(100),
    criticality_level VARCHAR(50),
    owner_contact_id INT REFERENCES contact(contact_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE third_party (
    third_party_id SERIAL PRIMARY KEY,
    company_name VARCHAR(255) NOT NULL,
    service_provided TEXT,
    contact_email VARCHAR(255)
);

CREATE TABLE asset_dependency (
    dependency_id SERIAL PRIMARY KEY,
    asset_id INT REFERENCES asset(asset_id),
    third_party_id INT REFERENCES third_party(third_party_id),
    dependency_type VARCHAR(100),
    notes TEXT
);

CREATE TABLE responsibility (
    responsibility_id SERIAL PRIMARY KEY,
    asset_id INT REFERENCES asset(asset_id),
    contact_id INT REFERENCES contact(contact_id),
    responsibility_type VARCHAR(100)
);

CREATE TABLE asset_history (
    history_id SERIAL PRIMARY KEY,
    asset_id INT REFERENCES asset(asset_id),
    old_criticality VARCHAR(50),
    new_criticality VARCHAR(50),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_asset_org ON asset(org_id);
CREATE INDEX idx_service_org ON service(org_id);
CREATE INDEX idx_dependency_asset ON asset_dependency(asset_id);


CREATE OR REPLACE FUNCTION track_asset_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.criticality_level IS DISTINCT FROM NEW.criticality_level THEN
        INSERT INTO asset_history (
            asset_id,
            old_criticality,
            new_criticality
        )
        VALUES (
            OLD.asset_id,
            OLD.criticality_level,
            NEW.criticality_level
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_asset_changes
AFTER UPDATE ON asset
FOR EACH ROW
EXECUTE FUNCTION track_asset_changes();
 CREATE VIEW acn_export AS
SELECT
    o.name AS organization,
    s.service_name,
    a.asset_name,
    a.asset_type,
    a.criticality_level,
    t.company_name AS third_party,
    c.full_name AS owner_name,
    c.email
FROM asset a
JOIN organization o ON a.org_id = o.org_id
LEFT JOIN service s ON a.service_id = s.service_id
LEFT JOIN contact c ON a.owner_contact_id = c.contact_id
LEFT JOIN asset_dependency d ON a.asset_id = d.asset_id
LEFT JOIN third_party t ON d.third_party_id = t.third_party_id;
