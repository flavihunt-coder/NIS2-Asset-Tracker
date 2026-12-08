-- =====================================================================
-- NIS2 Asset Tracker - test automatici
-- Uso:  createdb nis2_test
--       psql -d nis2_test -f nis2_asset_tracker.sql
--       psql -d nis2_test -f test_nis2_asset_tracker.sql
-- Ogni test stampa PASS o FAIL. Al termine compare il riepilogo.
-- =====================================================================
\set QUIET on
\pset footer off
\pset tuples_only on
\pset format unaligned
SET client_min_messages = notice;

CREATE TEMP TABLE test_result (n SERIAL, test TEXT, esito TEXT);

-- Procedura di supporto: esegue un comando che DEVE essere rifiutato
CREATE OR REPLACE FUNCTION pg_temp.expect_error(nome TEXT, comando TEXT)
RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE comando;
        INSERT INTO test_result(test, esito) VALUES (nome, 'FAIL (accettato)');
        RAISE NOTICE 'FAIL  %', nome;
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_result(test, esito) VALUES (nome, 'PASS');
        RAISE NOTICE 'PASS  % -> rifiutato: %', nome, SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Procedura di supporto: verifica una condizione
CREATE OR REPLACE FUNCTION pg_temp.check_true(nome TEXT, condizione BOOLEAN)
RETURNS void AS $$
BEGIN
    IF condizione THEN
        INSERT INTO test_result(test, esito) VALUES (nome, 'PASS');
        RAISE NOTICE 'PASS  %', nome;
    ELSE
        INSERT INTO test_result(test, esito) VALUES (nome, 'FAIL');
        RAISE NOTICE 'FAIL  %', nome;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 1. Dati di prova validi
-- ---------------------------------------------------------------------
INSERT INTO organization (name, tax_code, sector) VALUES
    ('Banca Alfa S.p.A.', '01111111111', 'Bancario'),
    ('Energia Beta S.r.l.', '02222222222', 'Energia');

INSERT INTO contact (org_id, full_name, role_name, email) VALUES
    (1, 'Mario Rossi',  'CISO',          'mario.rossi@alfa.it'),
    (1, 'Laura Bianchi','IT Manager',    'laura.bianchi@alfa.it'),
    (2, 'Paolo Verdi',  'Responsabile IT','paolo.verdi@beta.it');

INSERT INTO service (org_id, service_name, criticality_level) VALUES
    (1, 'Home banking', 'Critica'),
    (2, 'Telecontrollo rete', 'Alta');

INSERT INTO asset (org_id, service_id, asset_name, asset_type, criticality_level, owner_contact_id) VALUES
    (1, 1, 'srv-web-01', 'Server',   'Alta',  1),
    (1, 1, 'db-core-01', 'Database', 'Critica', 2),
    (2, 2, 'scada-01',   'SCADA',    'Alta',  3);

INSERT INTO third_party (company_name, service_provided) VALUES
    ('Cloud Gamma S.r.l.', 'Hosting IaaS'),
    ('Net Delta S.p.A.',   'Connettività');

INSERT INTO asset_dependency (asset_id, third_party_id, dependency_type) VALUES
    (1, 1, 'Hosting'), (1, 2, 'Rete'), (2, 1, 'Hosting');

INSERT INTO responsibility (asset_id, contact_id, responsibility_type) VALUES
    (1, 1, 'Responsabile sicurezza'), (1, 2, 'Amministratore tecnico');

\echo
\echo '== 1. Inserimento di dati validi =='
SELECT pg_temp.check_true('Organizzazioni inserite', (SELECT count(*) FROM organization) = 2);
SELECT pg_temp.check_true('Asset inseriti',          (SELECT count(*) FROM asset) = 3);
SELECT pg_temp.check_true('Dipendenze inserite',     (SELECT count(*) FROM asset_dependency) = 3);
SELECT pg_temp.check_true('Responsabilità inserite', (SELECT count(*) FROM responsibility) = 2);

-- ---------------------------------------------------------------------
-- 2. Vincoli di integrità: dati che devono essere rifiutati
-- ---------------------------------------------------------------------
\echo
\echo '== 2. Vincoli di integrità =='
SELECT pg_temp.expect_error('Asset senza organizzazione',
    $q$INSERT INTO asset (asset_name) VALUES ('x')$q$);
SELECT pg_temp.expect_error('Criticità non ammessa ("alta" minuscolo)',
    $q$INSERT INTO asset (org_id, asset_name, criticality_level) VALUES (1, 'x', 'alta')$q$);
SELECT pg_temp.expect_error('Criticità non ammessa nel servizio',
    $q$INSERT INTO service (org_id, service_name, criticality_level) VALUES (1, 'x', 'Urgente')$q$);
SELECT pg_temp.expect_error('Asset collegato a servizio di altra organizzazione',
    $q$INSERT INTO asset (org_id, service_id, asset_name) VALUES (1, 2, 'x')$q$);
SELECT pg_temp.expect_error('Asset con responsabile di altra organizzazione',
    $q$INSERT INTO asset (org_id, asset_name, owner_contact_id) VALUES (1, 'x', 3)$q$);
SELECT pg_temp.expect_error('Dipendenza duplicata',
    $q$INSERT INTO asset_dependency (asset_id, third_party_id) VALUES (1, 1)$q$);
SELECT pg_temp.expect_error('Responsabilità duplicata',
    $q$INSERT INTO responsibility (asset_id, contact_id, responsibility_type) VALUES (1, 1, 'Responsabile sicurezza')$q$);
SELECT pg_temp.expect_error('Dipendenza verso asset inesistente',
    $q$INSERT INTO asset_dependency (asset_id, third_party_id) VALUES (999, 1)$q$);
SELECT pg_temp.expect_error('E-mail del contatto duplicata',
    $q$INSERT INTO contact (org_id, full_name, email) VALUES (1, 'Altro', 'mario.rossi@alfa.it')$q$);
SELECT pg_temp.expect_error('Codice fiscale duplicato',
    $q$INSERT INTO organization (name, tax_code) VALUES ('Copia', '01111111111')$q$);
SELECT pg_temp.expect_error('Cancellazione di un asset con dipendenze',
    $q$DELETE FROM asset WHERE asset_id = 1$q$);

-- ---------------------------------------------------------------------
-- 3. Trigger dello storico della criticità
-- ---------------------------------------------------------------------
\echo
\echo '== 3. Trigger dello storico =='
UPDATE asset SET asset_name = 'srv-web-01b' WHERE asset_id = 1;          -- altro campo
SELECT pg_temp.check_true('Modifica di altro campo: nessuna riga nello storico',
    (SELECT count(*) FROM asset_history) = 0);

UPDATE asset SET criticality_level = 'Alta' WHERE asset_id = 1;          -- stesso valore
SELECT pg_temp.check_true('Stesso valore di criticità: nessuna riga nello storico',
    (SELECT count(*) FROM asset_history) = 0);

UPDATE asset SET criticality_level = 'Critica' WHERE asset_id = 1;       -- Alta -> Critica
SELECT pg_temp.check_true('Alta -> Critica registrata',
    EXISTS (SELECT 1 FROM asset_history WHERE asset_id = 1
            AND old_criticality = 'Alta' AND new_criticality = 'Critica'));

UPDATE asset SET criticality_level = NULL WHERE asset_id = 1;            -- Critica -> NULL
SELECT pg_temp.check_true('Critica -> NULL registrata (IS DISTINCT FROM)',
    EXISTS (SELECT 1 FROM asset_history WHERE asset_id = 1
            AND old_criticality = 'Critica' AND new_criticality IS NULL));

UPDATE asset SET criticality_level = 'Media' WHERE asset_id = 1;         -- NULL -> Media
SELECT pg_temp.check_true('NULL -> Media registrata',
    EXISTS (SELECT 1 FROM asset_history WHERE asset_id = 1
            AND old_criticality IS NULL AND new_criticality = 'Media'));

SELECT pg_temp.check_true('Storico con utente e data valorizzati',
    NOT EXISTS (SELECT 1 FROM asset_history WHERE changed_by IS NULL OR changed_at IS NULL));
SELECT pg_temp.check_true('Totale righe nello storico = 3',
    (SELECT count(*) FROM asset_history) = 3);

-- ---------------------------------------------------------------------
-- 4. Vista di esportazione
-- ---------------------------------------------------------------------
\echo
\echo '== 4. Vista acn_export =='
SELECT pg_temp.check_true('Asset con 2 fornitori compare su 2 righe',
    (SELECT count(*) FROM acn_export WHERE asset_id = 1) = 2);
SELECT pg_temp.check_true('Asset senza fornitori compare comunque (LEFT JOIN)',
    (SELECT count(*) FROM acn_export WHERE asset_id = 3 AND third_party IS NULL) = 1);
SELECT pg_temp.check_true('Tutti gli asset presenti nella vista',
    (SELECT count(DISTINCT asset_id) FROM acn_export) = (SELECT count(*) FROM asset));

-- ---------------------------------------------------------------------
-- Riepilogo
-- ---------------------------------------------------------------------
\pset tuples_only off
\pset format aligned
\echo
\echo '== Contenuto dello storico =='
SELECT asset_id, old_criticality, new_criticality, changed_by FROM asset_history ORDER BY history_id;

\echo '== Contenuto della vista acn_export =='
SELECT asset_id, organization, service_name, asset_name, criticality_level, third_party, owner_name
FROM acn_export ORDER BY asset_id, third_party;

\echo '== Riepilogo =='
SELECT count(*) FILTER (WHERE esito = 'PASS') AS superati,
       count(*) FILTER (WHERE esito <> 'PASS') AS falliti,
       count(*) AS totale
FROM test_result;
