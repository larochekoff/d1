-- 1) Table clients
CREATE TABLE clients (
    id_client INT IDENTITY(1,1) PRIMARY KEY,
    nom       VARCHAR(100) NOT NULL,
    email     VARCHAR(150) NOT NULL,
    ville     VARCHAR(100),
    statut    VARCHAR(10) NOT NULL CONSTRAINT df_clients_statut DEFAULT 'actif',
    CONSTRAINT uq_clients_email UNIQUE (email),
    CONSTRAINT chk_clients_statut CHECK (statut IN ('actif', 'inactif')),
    CONSTRAINT chk_clients_email CHECK (email LIKE '%@%')
);



-- 2) Table produits
CREATE TABLE produits (
    id_produit INT IDENTITY(1,1) PRIMARY KEY,
    nom        VARCHAR(150) NOT NULL,
    categorie  VARCHAR(100) NOT NULL,
    prix_unitaire DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_produits_prix CHECK (prix_unitaire >= 0),
    CONSTRAINT uq_produits_nom_categorie UNIQUE (nom, categorie)
);



-- 3) Table achats
CREATE TABLE achats (
    id_achat INT IDENTITY(1,1) PRIMARY KEY,
    id_client INT NOT NULL,
    id_produit INT NOT NULL,
    quantite  INT NOT NULL,
    prix_unitaire_achete DECIMAL(10,2) NOT NULL,
    date_achat DATE NOT NULL,

   

    CONSTRAINT chk_achats_quantite CHECK (quantite > 0),
    CONSTRAINT chk_achats_prix CHECK (prix_unitaire_achete >= 0),

    CONSTRAINT fk_achats_clients
        FOREIGN KEY (id_client)
        REFERENCES clients(id_client)
        ON DELETE CASCADE,

    CONSTRAINT fk_achats_produits
        FOREIGN KEY (id_produit)
        REFERENCES produits(id_produit)
        ON DELETE NO ACTION
);




-- Index utiles pour les analyses (bonus)
CREATE INDEX idx_achats_client_date
ON achats (id_client, date_achat);

CREATE INDEX idx_achats_produit_date
ON achats (id_produit, date_achat);

CREATE INDEX idx_clients_ville
ON clients (ville);

-- Insertion d'enregistre sur la table Clients
INSERT INTO clients (nom, email, ville) VALUES
('Alice Martin',  'alice@example.com',  'Paris'),
('Bruno Leblanc', 'bruno@example.com',  'Lyon'),
('Chlo� Bernard', 'chloe@example.com',  'Marseille'),
('David Moreau',  'david@example.com',  'Lille'),
('Emma Rousseau', 'emma@example.com',   'Paris');

select * from clients;

-- Insertion d'enregistrement sur la table Peoduits
INSERT INTO produits (nom, categorie, prix_unitaire) VALUES
('Casque Bluetooth',  'Audio',         79.90),
('Clavier m�canique', 'Informatique',  99.00),
('Souris sans fil',   'Informatique',  39.50),
('Enceinte portable', 'Audio',         59.00),
('Webcam HD',         'Informatique',  49.90);

select * from produits;

--- Enregistrement des achats
INSERT INTO achats (id_client, id_produit, quantite, prix_unitaire_achete, date_achat) VALUES
(1, 1, 1, 75.00, '2025-01-05'),
(1, 3, 2, 35.00, '2025-02-10'),
(2, 2, 1, 99.00, '2025-02-14'),
(2, 4, 1, 55.00, '2025-03-02'),
(3, 3, 3, 37.00, '2025-03-20'),
(3, 5, 1, 49.90, '2025-03-25'),
(4, 1, 2, 78.00, '2025-04-01'),
(4, 2, 1, 95.00, '2025-04-10'),
(4, 4, 1, 59.00, '2025-04-15'),
(5, 5, 2, 45.00, '2025-05-05'),
(5, 3, 1, 39.50, '2025-05-08'),
(1, 2, 1, 92.00, '2025-05-20');

--- D�pense total des clients
SELECT c.nom,
       SUM(a.quantite * a.prix_unitaire_achete) AS total_depense
FROM clients c
JOIN achats a ON c.id_client = a.id_client
GROUP BY c.nom
ORDER BY total_depense DESC;

--- CA par produit
SELECT TOP 3 p.nom,
       SUM(a.quantite * a.prix_unitaire_achete) AS ca
FROM produits p
JOIN achats a ON p.id_produit = a.id_produit
GROUP BY p.nom
ORDER BY ca DESC;

--- CA Mensuel
SELECT FORMAT(date_achat, 'yyyy-MM') AS mois,
       SUM(quantite * prix_unitaire_achete) AS ca
FROM achats
GROUP BY FORMAT(date_achat, 'yyyy-MM')
ORDER BY mois;

--- Pourcentage du CA pour chaque cat�gorie
SELECT p.categorie,
       ROUND(
         100.0 * SUM(a.quantite * a.prix_unitaire_achete)
         / SUM(SUM(a.quantite * a.prix_unitaire_achete)) OVER (), 2
       ) AS part_pct
FROM produits p
JOIN achats a ON p.id_produit = a.id_produit
GROUP BY p.categorie;

--- Classement des clients
SELECT c.nom,
       SUM(a.quantite * a.prix_unitaire_achete) AS depense,
       RANK() OVER (ORDER BY SUM(a.quantite * a.prix_unitaire_achete) DESC) AS rang
FROM clients c
JOIN achats a ON c.id_client = a.id_client
GROUP BY c.nom;

--- CA trimestriel
WITH ca_mensuel AS (
    SELECT
        DATEFROMPARTS(YEAR(date_achat), MONTH(date_achat), 3) AS mois,
        SUM(quantite * prix_unitaire_achete) AS ca
    FROM achats
    GROUP BY YEAR(date_achat), MONTH(date_achat)
)
SELECT mois,
       SUM(ca) OVER (
           ORDER BY mois
           ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS ca_cumule_3_mois
FROM ca_mensuel
ORDER BY mois;

--- Moyenne par client

SELECT c.nom,
       AVG(a.quantite * a.prix_unitaire_achete) AS panier_moyen
FROM clients c
JOIN achats a ON c.id_client = a.id_client
GROUP BY c.nom;

--- CA > 1000
SELECT p.nom,
       SUM(a.quantite * a.prix_unitaire_achete) AS ca
FROM produits p
JOIN achats a ON p.id_produit = a.id_produit
GROUP BY p.nom
HAVING SUM(a.quantite * a.prix_unitaire_achete) > 100;

--- CA par ville 
SELECT c.ville,
       SUM(a.quantite * a.prix_unitaire_achete) AS ca
FROM clients c
JOIN achats a ON c.id_client = a.id_client
WHERE c.statut = 'actif'
GROUP BY c.ville;

--- Ecart des prix
SELECT a.id_achat,
       p.nom,
       a.prix_unitaire_achete - p.prix_unitaire AS ecart_prix
FROM achats a
JOIN produits p ON a.id_produit = p.id_produit;

--- CA des prix du catalogue 
--CREATE VIEW v_ca_mensuel_categorie AS
SELECT
    DATEFROMPARTS(YEAR(a.date_achat), MONTH(a.date_achat), 1) AS mois,
    p.categorie,
    SUM(a.quantite * a.prix_unitaire_achete) AS ca
FROM achats a
JOIN produits p ON a.id_produit = p.id_produit
GROUP BY YEAR(a.date_achat), MONTH(a.date_achat), p.categorie; 









