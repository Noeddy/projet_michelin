-- Projet Michelin - INSA Lyon
-- MariaDB : structure et initialisation des tables MQTT
-- La base doit deja exister. Les anciennes tables sont conservees.
-- Executer sur les nouvelles tables vides (initialisation unique).

USE `enrouleur_michelin`;
SET NAMES utf8mb4;
SET @OLD_TIME_ZONE = @@TIME_ZONE;
SET TIME_ZONE = '+00:00';

-- =====================================================
-- TABLE : Noeuds
-- =====================================================
CREATE TABLE IF NOT EXISTS `Noeuds` (
    `Id` INT NOT NULL AUTO_INCREMENT,
    `Id_parent` INT DEFAULT NULL,
    `nom` VARCHAR(100) NOT NULL,
    PRIMARY KEY (`Id`),
    CONSTRAINT `Noeuds_Parent_FK`
        FOREIGN KEY (`Id_parent`) REFERENCES `Noeuds` (`Id`)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABLE : Variables
-- =====================================================
CREATE TABLE IF NOT EXISTS `Variables` (
    `Id` INT NOT NULL AUTO_INCREMENT,
    `Id_noeud` INT NOT NULL,
    `nom` VARCHAR(100) NOT NULL,
    `unite` VARCHAR(20) DEFAULT NULL,
    `topic_mqtt` VARCHAR(512) COLLATE utf8mb4_bin NOT NULL,
    `categorie` VARCHAR(30) NOT NULL,
    `type_donnee` VARCHAR(20) NOT NULL,
    PRIMARY KEY (`Id`),
    UNIQUE KEY `Variables_Topic_UK` (`topic_mqtt`),
    CONSTRAINT `Variables_Noeuds_FK`
        FOREIGN KEY (`Id_noeud`) REFERENCES `Noeuds` (`Id`)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- TABLE : Historique
-- =====================================================
CREATE TABLE IF NOT EXISTS `Historique` (
    `Id` BIGINT NOT NULL AUTO_INCREMENT,
    `Id_variable` INT NOT NULL,
    `timestamp` TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `valeur` JSON NOT NULL,
    PRIMARY KEY (`Id`),
    INDEX `Historique_Variable_Timestamp_IDX` (`Id_variable`, `timestamp`),
    CONSTRAINT `Historique_Variables_FK`
        FOREIGN KEY (`Id_variable`) REFERENCES `Variables` (`Id`)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- INITIALISATION : Noeuds (21 noeuds)
-- =====================================================
START TRANSACTION;
INSERT INTO `Noeuds` (`Id`, `Id_parent`, `nom`) VALUES
    (1, NULL, 'banc_01'),
    (2, 1, 'entrees_physiques'),
    (3, 1, 'entrees_ihm'),
    (4, 3, 'commandes_generales'),
    (5, 3, 'produit'),
    (6, 3, 'mode_auto'),
    (7, 3, 'mode_manu'),
    (8, 7, 'moteur_1'),
    (9, 7, 'moteur_2'),
    (10, 1, 'moteur_1'),
    (11, 10, 'mesures'),
    (12, 10, 'consignes'),
    (13, 1, 'moteur_2'),
    (14, 13, 'mesures'),
    (15, 13, 'consignes'),
    (16, 1, 'capteur_dist_1'),
    (17, 16, 'mesures'),
    (18, 1, 'capteur_dist_2'),
    (19, 18, 'mesures'),
    (20, 1, 'tensiometre'),
    (21, 20, 'mesures');

-- =====================================================
-- INITIALISATION : Variables (33 variables)
-- Types et unites a valider avec les donnees sources.
-- Le nom vitesse_auto_mot_ est conserve tel que fourni.
-- =====================================================
SET @prefix = 'insa/lyon/ge_isip/banc_01/';

INSERT INTO `Variables`
    (`Id_noeud`, `nom`, `unite`, `topic_mqtt`, `categorie`, `type_donnee`)
VALUES
    -- Etat machine
    (1, 'etat_machine', NULL, CONCAT(@prefix, 'etat_machine'), 'etat', 'STRING'),

    -- Entrees physiques
    (2, 'btn_on', NULL, CONCAT(@prefix, 'entrees_physiques/btn_on'), 'entree', 'BOOL'),
    (2, 'btn_off', NULL, CONCAT(@prefix, 'entrees_physiques/btn_off'), 'entree', 'BOOL'),
    (2, 'btn_au', NULL, CONCAT(@prefix, 'entrees_physiques/btn_au'), 'entree', 'BOOL'),
    (2, 'btn_acq', NULL, CONCAT(@prefix, 'entrees_physiques/btn_acq'), 'entree', 'BOOL'),
    (2, 'auto_manu', NULL, CONCAT(@prefix, 'entrees_physiques/auto_manu'), 'entree', 'BOOL'),
    (2, 'porte_ouverte_1', NULL, CONCAT(@prefix, 'entrees_physiques/porte_ouverte_1'), 'entree', 'BOOL'),
    (2, 'porte_ouverte_2', NULL, CONCAT(@prefix, 'entrees_physiques/porte_ouverte_2'), 'entree', 'BOOL'),
    (2, 'pedale', NULL, CONCAT(@prefix, 'entrees_physiques/pedale'), 'entree', 'BOOL'),

    -- IHM : commandes generales
    (4, 'auto_manu', NULL, CONCAT(@prefix, 'entrees_ihm/commandes_generales/auto_manu'), 'commande', 'BOOL'),
    (4, 'btn_au_ihm', NULL, CONCAT(@prefix, 'entrees_ihm/commandes_generales/btn_au_ihm'), 'commande', 'BOOL'),
    (4, 'btn_acq_ihm', NULL, CONCAT(@prefix, 'entrees_ihm/commandes_generales/btn_acq_ihm'), 'commande', 'BOOL'),
    (4, 'btn_on_ihm', NULL, CONCAT(@prefix, 'entrees_ihm/commandes_generales/btn_on_ihm'), 'commande', 'BOOL'),
    (4, 'btn_off_ihm', NULL, CONCAT(@prefix, 'entrees_ihm/commandes_generales/btn_off_ihm'), 'commande', 'BOOL'),

    -- IHM : produit
    (5, 'diametre_produit', 'mm', CONCAT(@prefix, 'entrees_ihm/produit/diametre_produit'), 'parametre', 'FLOAT'),
    (5, 'type_produit', NULL, CONCAT(@prefix, 'entrees_ihm/produit/type_produit'), 'parametre', 'STRING'),

    -- IHM : mode automatique
    (6, 'btn_stop_auto', NULL, CONCAT(@prefix, 'entrees_ihm/mode_auto/btn_stop_auto'), 'commande', 'BOOL'),
    (6, 'vitesse_auto_mot_', 'tr/min', CONCAT(@prefix, 'entrees_ihm/mode_auto/vitesse_auto_mot_'), 'consigne', 'FLOAT'),
    (6, 'sens_mot_auto', NULL, CONCAT(@prefix, 'entrees_ihm/mode_auto/sens_mot_auto'), 'commande', 'BOOL'),
    (6, 'epaisseur1_cons', 'mm', CONCAT(@prefix, 'entrees_ihm/mode_auto/epaisseur1_cons'), 'consigne', 'FLOAT'),

    -- IHM : mode manuel, moteur 1
    (8, 'vitesse_manu_mot_1', 'tr/min', CONCAT(@prefix, 'entrees_ihm/mode_manu/moteur_1/vitesse_manu_mot_1'), 'consigne', 'FLOAT'),
    (8, 'sens_mot_1_manu', NULL, CONCAT(@prefix, 'entrees_ihm/mode_manu/moteur_1/sens_mot_1_manu'), 'commande', 'BOOL'),

    -- IHM : mode manuel, moteur 2
    (9, 'vitesse_manu_mot_2', 'tr/min', CONCAT(@prefix, 'entrees_ihm/mode_manu/moteur_2/vitesse_manu_mot_2'), 'consigne', 'FLOAT'),
    (9, 'sens_mot_2_manu', NULL, CONCAT(@prefix, 'entrees_ihm/mode_manu/moteur_2/sens_mot_2_manu'), 'commande', 'BOOL'),

    -- Moteur 1
    (11, 'vitesse', 'tr/min', CONCAT(@prefix, 'moteur_1/mesures/vitesse'), 'mesure', 'FLOAT'),
    (11, 'couple', 'N.m', CONCAT(@prefix, 'moteur_1/mesures/couple'), 'mesure', 'FLOAT'),
    (12, 'vitesse', 'tr/min', CONCAT(@prefix, 'moteur_1/consignes/vitesse'), 'consigne', 'FLOAT'),

    -- Moteur 2
    (14, 'vitesse', 'tr/min', CONCAT(@prefix, 'moteur_2/mesures/vitesse'), 'mesure', 'FLOAT'),
    (14, 'couple', 'N.m', CONCAT(@prefix, 'moteur_2/mesures/couple'), 'mesure', 'FLOAT'),
    (15, 'vitesse', 'tr/min', CONCAT(@prefix, 'moteur_2/consignes/vitesse'), 'consigne', 'FLOAT'),

    -- Capteurs de distance
    (17, 'rayon_bobine_1', 'mm', CONCAT(@prefix, 'capteur_dist_1/mesures/rayon_bobine_1'), 'mesure', 'FLOAT'),
    (19, 'rayon_bobine_2', 'mm', CONCAT(@prefix, 'capteur_dist_2/mesures/rayon_bobine_2'), 'mesure', 'FLOAT'),

    -- Tensiometre
    (21, 'tension_fil', 'N', CONCAT(@prefix, 'tensiometre/mesures/tension_fil'), 'mesure', 'FLOAT');
COMMIT;

-- Exemple d'insertion (non execute) :
-- INSERT INTO `Historique` (`Id_variable`, `valeur`)
-- SELECT `Id`, '1500.25' FROM `Variables`
-- WHERE `topic_mqtt` = 'insa/lyon/ge_isip/banc_01/moteur_1/mesures/vitesse';

SET TIME_ZONE = @OLD_TIME_ZONE;
