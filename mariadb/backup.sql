/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.20-13.1.2-MariaDB, for debian-linux-gnu (aarch64)
--
-- Host: localhost    Database: enrouleur_michelin
-- ------------------------------------------------------
-- Server version	13.1.2-MariaDB-ubu2604

SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT;
SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS;
SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION;
SET NAMES utf8mb4;
SET @OLD_TIME_ZONE=@@TIME_ZONE;
SET TIME_ZONE='+00:00';
SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0;
SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0;
SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO';
/*M!100616 SET @OLD_NOTE_VERBOSITY=@@NOTE_VERBOSITY, NOTE_VERBOSITY=0 */;

--
-- Current Database: `enrouleur_michelin`
--

CREATE DATABASE IF NOT EXISTS `enrouleur_michelin` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;

USE `enrouleur_michelin`;

--
-- Table structure for table `Capteurs`
--

DROP TABLE IF EXISTS `Capteurs`;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
CREATE TABLE `Capteurs` (
  `Id` int(11) NOT NULL AUTO_INCREMENT,
  `Id_entree` int(11) DEFAULT NULL,
  `nom` varchar(20) DEFAULT NULL,
  `unite` varchar(10) DEFAULT NULL,
  PRIMARY KEY (`Id`),
  KEY `Capteurs_Entrees_FK` (`Id_entree`),
  CONSTRAINT `Capteurs_Entrees_FK` FOREIGN KEY (`Id_entree`) REFERENCES `Entrees` (`Id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;
SET character_set_client = @saved_cs_client;

--
-- Dumping data for table `Capteurs`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `Capteurs` WRITE;
ALTER TABLE `Capteurs` DISABLE KEYS;
INSERT INTO `Capteurs` VALUES
(1,2,'capteur vitesse 1','tr/min');
ALTER TABLE `Capteurs` ENABLE KEYS;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `Entrees`
--

DROP TABLE IF EXISTS `Entrees`;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
CREATE TABLE `Entrees` (
  `Id` int(11) NOT NULL AUTO_INCREMENT,
  `nom` varchar(20) DEFAULT NULL,
  PRIMARY KEY (`Id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;
SET character_set_client = @saved_cs_client;

--
-- Dumping data for table `Entrees`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `Entrees` WRITE;
ALTER TABLE `Entrees` DISABLE KEYS;
INSERT INTO `Entrees` VALUES
(1,'entrees physiques'),
(2,'Moteur 1');
ALTER TABLE `Entrees` ENABLE KEYS;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `Mesures`
--

DROP TABLE IF EXISTS `Mesures`;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
CREATE TABLE `Mesures` (
  `Id` int(11) NOT NULL AUTO_INCREMENT,
  `Id_capteur` int(11) DEFAULT NULL,
  `timestamp` timestamp NULL DEFAULT NULL,
  `valeur` float DEFAULT NULL,
  PRIMARY KEY (`Id`),
  KEY `Mesures_Capteurs_FK` (`Id_capteur`),
  CONSTRAINT `Mesures_Capteurs_FK` FOREIGN KEY (`Id_capteur`) REFERENCES `Capteurs` (`Id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;
SET character_set_client = @saved_cs_client;

--
-- Dumping data for table `Mesures`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `Mesures` WRITE;
ALTER TABLE `Mesures` DISABLE KEYS;
ALTER TABLE `Mesures` ENABLE KEYS;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;
SET TIME_ZONE=@OLD_TIME_ZONE;

SET SQL_MODE=@OLD_SQL_MODE;
SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS;
SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS;
SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT;
SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS;
SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION;
/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2026-12-08  9:09:39
