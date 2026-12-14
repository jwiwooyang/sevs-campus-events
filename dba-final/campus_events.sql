-- =====================================================================
--  SEVS: Campus Event Booking System
--  COMP 018 Database Administration - Final Project database dump
--  Engine: MySQL 8.0 (InnoDB, utf8mb4)
--
--  Contents
--    DDL ....... 11 tables (10 business tables + audit_log) with PK, FK,
--                UNIQUE, CHECK, NOT NULL, DEFAULT and ENUM constraints
--    DML ....... sample data for every table
--    Views ..... v_user_directory, v_ticket_availability, v_event_catalog,
--                v_event_sales_report, v_booking_summary
--    Function .. fn_seats_remaining
--    Procedures  sp_book_tickets, sp_process_payment, sp_cancel_booking,
--                sp_organization_report
--    Triggers .. 5 BEFORE (validation, SIGNAL SQLSTATE '45000')
--                4 AFTER  (audit_log)
--    Security .. roles sevs_app / sevs_report and app account sevs_web
--
--  Restore:   mysql -u root -p < campus_events.sql
--  Backup:    mysqldump -u root -p --databases campus_events --routines
--               --triggers --events --single-transaction > campus_events.sql
-- =====================================================================

-- MySQL dump 10.13  Distrib 8.0.46, for Linux (x86_64)
--
-- Host: localhost    Database: campus_events
-- ------------------------------------------------------
-- Server version	8.0.46-0ubuntu0.24.04.6

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `campus_events`
--

/*!40000 DROP DATABASE IF EXISTS `campus_events`*/;

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `campus_events` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `campus_events`;

--
-- Table structure for table `audit_log`
--

DROP TABLE IF EXISTS `audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_log` (
  `audit_id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `table_name` varchar(64) NOT NULL,
  `record_id` int unsigned NOT NULL,
  `action` enum('INSERT','UPDATE','DELETE') NOT NULL,
  `old_value` varchar(255) DEFAULT NULL,
  `new_value` varchar(255) DEFAULT NULL,
  `changed_by` varchar(100) NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`audit_id`),
  KEY `idx_audit_table_record` (`table_name`,`record_id`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_log`
--

LOCK TABLES `audit_log` WRITE;
/*!40000 ALTER TABLE `audit_log` DISABLE KEYS */;
INSERT INTO `audit_log` VALUES (1,'payments',16,'INSERT',NULL,'booking=21 amount=300.00 gcash paid','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (2,'bookings',21,'UPDATE','status=pending','status=confirmed','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (3,'payments',17,'INSERT',NULL,'booking=22 amount=300.00 card paid','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (4,'bookings',22,'UPDATE','status=pending','status=confirmed','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (5,'payments',18,'INSERT',NULL,'booking=16 amount=150.00 gcash paid','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (6,'bookings',16,'UPDATE','status=pending','status=confirmed','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (7,'bookings',15,'UPDATE','status=confirmed','status=cancelled','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (8,'payments',12,'UPDATE','status=paid','status=refunded','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (9,'users',2,'UPDATE','password_hash','password changed','root@localhost','2026-12-14 22:17:35');
INSERT INTO `audit_log` VALUES (10,'events',10,'UPDATE','status=draft','status=published','root@localhost','2026-12-14 22:17:35');
/*!40000 ALTER TABLE `audit_log` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `booking_items`
--

DROP TABLE IF EXISTS `booking_items`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `booking_items` (
  `booking_item_id` int unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` int unsigned NOT NULL,
  `ticket_type_id` int unsigned NOT NULL,
  `quantity` int unsigned NOT NULL,
  `unit_price` decimal(10,2) NOT NULL,
  PRIMARY KEY (`booking_item_id`),
  UNIQUE KEY `uq_bi_booking_type` (`booking_id`,`ticket_type_id`),
  KEY `fk_bi_ticket_type` (`ticket_type_id`),
  CONSTRAINT `fk_bi_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`booking_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_bi_ticket_type` FOREIGN KEY (`ticket_type_id`) REFERENCES `ticket_types` (`ticket_type_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `chk_bi_price` CHECK ((`unit_price` >= 0)),
  CONSTRAINT `chk_bi_quantity` CHECK ((`quantity` between 1 and 10))
) ENGINE=InnoDB AUTO_INCREMENT=26 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_items`
--

LOCK TABLES `booking_items` WRITE;
/*!40000 ALTER TABLE `booking_items` DISABLE KEYS */;
INSERT INTO `booking_items` VALUES (1,1,1,2,50.00);
INSERT INTO `booking_items` VALUES (2,2,1,2,50.00);
INSERT INTO `booking_items` VALUES (3,3,1,1,50.00);
INSERT INTO `booking_items` VALUES (4,4,2,1,0.00);
INSERT INTO `booking_items` VALUES (5,5,2,1,0.00);
INSERT INTO `booking_items` VALUES (6,6,2,1,0.00);
INSERT INTO `booking_items` VALUES (7,7,3,1,120.00);
INSERT INTO `booking_items` VALUES (8,8,3,2,120.00);
INSERT INTO `booking_items` VALUES (9,9,4,3,80.00);
INSERT INTO `booking_items` VALUES (10,10,4,3,80.00);
INSERT INTO `booking_items` VALUES (11,11,5,2,250.00);
INSERT INTO `booking_items` VALUES (12,12,4,1,80.00);
INSERT INTO `booking_items` VALUES (13,13,6,1,100.00);
INSERT INTO `booking_items` VALUES (14,14,7,2,150.00);
INSERT INTO `booking_items` VALUES (15,14,9,1,500.00);
INSERT INTO `booking_items` VALUES (16,15,8,1,250.00);
INSERT INTO `booking_items` VALUES (17,16,7,1,150.00);
INSERT INTO `booking_items` VALUES (18,17,10,1,0.00);
INSERT INTO `booking_items` VALUES (19,18,11,4,100.00);
INSERT INTO `booking_items` VALUES (20,18,12,1,300.00);
INSERT INTO `booking_items` VALUES (21,19,13,1,200.00);
INSERT INTO `booking_items` VALUES (22,20,11,2,100.00);
INSERT INTO `booking_items` VALUES (23,21,7,2,150.00);
INSERT INTO `booking_items` VALUES (24,22,11,3,100.00);
INSERT INTO `booking_items` VALUES (25,23,13,1,200.00);
/*!40000 ALTER TABLE `booking_items` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_booking_items_before_insert` BEFORE INSERT ON `booking_items` FOR EACH ROW BEGIN
  DECLARE v_capacity INT;
  DECLARE v_status   VARCHAR(20);
  DECLARE v_sold     INT;

  SELECT t.quantity, e.status INTO v_capacity, v_status
  FROM ticket_types t JOIN events e ON e.event_id = t.event_id
  WHERE t.ticket_type_id = NEW.ticket_type_id;

  IF v_status <> 'published' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot book tickets for an event that is not published';
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = NEW.ticket_type_id AND b.status <> 'cancelled';

  IF v_sold + NEW.quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ticket type is sold out';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `bookings`
--

DROP TABLE IF EXISTS `bookings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `bookings` (
  `booking_id` int unsigned NOT NULL AUTO_INCREMENT,
  `user_id` int unsigned NOT NULL,
  `status` enum('pending','confirmed','cancelled') NOT NULL DEFAULT 'pending',
  `booked_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`booking_id`),
  KEY `fk_bookings_user` (`user_id`),
  KEY `idx_bookings_status` (`status`),
  CONSTRAINT `fk_bookings_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=24 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `bookings`
--

LOCK TABLES `bookings` WRITE;
/*!40000 ALTER TABLE `bookings` DISABLE KEYS */;
INSERT INTO `bookings` VALUES (1,2,'confirmed','2026-08-15 18:00:00');
INSERT INTO `bookings` VALUES (2,3,'confirmed','2026-08-15 19:30:00');
INSERT INTO `bookings` VALUES (3,5,'confirmed','2026-08-18 12:10:00');
INSERT INTO `bookings` VALUES (4,2,'confirmed','2026-09-05 13:00:00');
INSERT INTO `bookings` VALUES (5,3,'confirmed','2026-09-05 14:00:00');
INSERT INTO `bookings` VALUES (6,7,'confirmed','2026-09-06 09:20:00');
INSERT INTO `bookings` VALUES (7,2,'confirmed','2026-10-01 10:00:00');
INSERT INTO `bookings` VALUES (8,11,'confirmed','2026-10-02 08:45:00');
INSERT INTO `bookings` VALUES (9,2,'confirmed','2026-11-28 17:00:00');
INSERT INTO `bookings` VALUES (10,3,'confirmed','2026-11-28 17:30:00');
INSERT INTO `bookings` VALUES (11,6,'confirmed','2026-11-29 20:00:00');
INSERT INTO `bookings` VALUES (12,8,'cancelled','2026-11-30 21:00:00');
INSERT INTO `bookings` VALUES (13,10,'cancelled','2026-11-01 09:00:00');
INSERT INTO `bookings` VALUES (14,2,'confirmed','2026-12-02 09:00:00');
INSERT INTO `bookings` VALUES (15,5,'cancelled','2026-12-03 15:30:00');
INSERT INTO `bookings` VALUES (16,6,'confirmed','2026-12-04 11:00:00');
INSERT INTO `bookings` VALUES (17,7,'confirmed','2026-12-05 08:15:00');
INSERT INTO `bookings` VALUES (18,8,'confirmed','2026-12-06 19:40:00');
INSERT INTO `bookings` VALUES (19,11,'confirmed','2026-12-08 10:00:00');
INSERT INTO `bookings` VALUES (20,3,'pending','2026-12-10 22:05:00');
INSERT INTO `bookings` VALUES (21,10,'confirmed','2026-12-14 22:17:35');
INSERT INTO `bookings` VALUES (22,5,'confirmed','2026-12-14 22:17:35');
INSERT INTO `bookings` VALUES (23,8,'pending','2026-12-14 22:17:35');
/*!40000 ALTER TABLE `bookings` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_bookings_after_update` AFTER UPDATE ON `bookings` FOR EACH ROW BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('bookings', NEW.booking_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `categories`
--

DROP TABLE IF EXISTS `categories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `categories` (
  `category_id` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(50) NOT NULL,
  `description` text,
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `uq_categories_name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `categories`
--

LOCK TABLES `categories` WRITE;
/*!40000 ALTER TABLE `categories` DISABLE KEYS */;
INSERT INTO `categories` VALUES (1,'Workshop','Hands-on learning sessions');
INSERT INTO `categories` VALUES (2,'Concert','Live music');
INSERT INTO `categories` VALUES (3,'Talk','Talks, forums and panel discussions');
INSERT INTO `categories` VALUES (4,'Competition','Hackathons, debates and contests');
INSERT INTO `categories` VALUES (5,'Social','Socials, fairs and community nights');
/*!40000 ALTER TABLE `categories` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `events`
--

DROP TABLE IF EXISTS `events`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `events` (
  `event_id` int unsigned NOT NULL AUTO_INCREMENT,
  `organizer_id` int unsigned NOT NULL,
  `organization_id` int unsigned NOT NULL,
  `venue_id` int unsigned NOT NULL,
  `category_id` int unsigned NOT NULL,
  `title` varchar(150) NOT NULL,
  `description` text,
  `start_time` datetime NOT NULL,
  `end_time` datetime NOT NULL,
  `status` enum('draft','published','cancelled','completed') NOT NULL DEFAULT 'draft',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`event_id`),
  KEY `fk_events_organizer` (`organizer_id`),
  KEY `fk_events_organization` (`organization_id`),
  KEY `fk_events_venue` (`venue_id`),
  KEY `fk_events_category` (`category_id`),
  KEY `idx_events_start_time` (`start_time`),
  KEY `idx_events_status_start` (`status`,`start_time`),
  CONSTRAINT `fk_events_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`category_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_events_organization` FOREIGN KEY (`organization_id`) REFERENCES `organizations` (`organization_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_events_organizer` FOREIGN KEY (`organizer_id`) REFERENCES `users` (`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_events_venue` FOREIGN KEY (`venue_id`) REFERENCES `venues` (`venue_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `chk_events_time` CHECK ((`end_time` > `start_time`))
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `events`
--

LOCK TABLES `events` WRITE;
/*!40000 ALTER TABLE `events` DISABLE KEYS */;
INSERT INTO `events` VALUES (1,1,3,1,2,'Freshmen Welcome Night','Music, games and org booths to welcome the new iskolars.','2026-08-22 18:00:00','2026-08-22 22:00:00','completed','2026-07-15 10:00:00');
INSERT INTO `events` VALUES (2,1,1,2,1,'Intro to Figma','Beginner UI design workshop. Bring a laptop.','2026-09-12 13:00:00','2026-09-12 16:00:00','completed','2026-08-10 10:00:00');
INSERT INTO `events` VALUES (3,9,4,1,3,'Women in Tech Forum','Panel of alumnae working in the tech industry.','2026-10-08 10:00:00','2026-10-08 15:00:00','completed','2026-09-01 10:00:00');
INSERT INTO `events` VALUES (4,1,3,3,2,'Paskuhan sa PUP','The university Christmas concert and fair.','2026-12-05 17:00:00','2026-12-05 22:00:00','completed','2026-11-01 10:00:00');
INSERT INTO `events` VALUES (5,4,5,6,4,'Inter-College Debate Cup','Parliamentary debate tournament between colleges.','2026-11-20 08:00:00','2026-11-20 17:00:00','cancelled','2026-10-15 10:00:00');
INSERT INTO `events` VALUES (6,1,1,1,1,'Web Dev Summit','A full day of talks and workshops on modern web development.','2027-02-10 09:00:00','2027-02-10 17:00:00','published','2026-11-25 10:00:00');
INSERT INTO `events` VALUES (7,1,1,2,1,'SQL Bootcamp','From SELECT to stored procedures in one afternoon.','2027-01-20 13:00:00','2027-01-20 16:00:00','published','2026-11-25 11:00:00');
INSERT INTO `events` VALUES (8,4,2,5,2,'Battle of the Bands','Campus bands compete for the Sinta Cup.','2027-03-05 18:00:00','2027-03-05 22:00:00','published','2026-11-28 09:00:00');
INSERT INTO `events` VALUES (9,9,4,4,4,'HackHer 2027','24-hour hackathon for women and allies.','2027-02-20 08:00:00','2027-02-21 08:00:00','published','2026-12-01 09:00:00');
INSERT INTO `events` VALUES (10,9,1,4,3,'Cloud Careers Talk','Industry speakers on careers in cloud computing.','2027-03-12 13:00:00','2027-03-12 16:00:00','published','2026-12-10 09:00:00');
/*!40000 ALTER TABLE `events` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_events_after_update` AFTER UPDATE ON `events` FOR EACH ROW BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('events', NEW.event_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `organizations`
--

DROP TABLE IF EXISTS `organizations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `organizations` (
  `organization_id` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `short_name` varchar(20) NOT NULL,
  `description` text,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`organization_id`),
  UNIQUE KEY `uq_org_name` (`name`),
  UNIQUE KEY `uq_org_short` (`short_name`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `organizations`
--

LOCK TABLES `organizations` WRITE;
/*!40000 ALTER TABLE `organizations` DISABLE KEYS */;
INSERT INTO `organizations` VALUES (1,'Iskolar Developers Society','IDS','Student developers building for the PUP community','2026-07-01 09:00:00');
INSERT INTO `organizations` VALUES (2,'Sinta Music Collective','SMC','Bands, choirs and open mics on campus','2026-07-01 09:00:00');
INSERT INTO `organizations` VALUES (3,'Central Student Council','CSC','The student government of the university','2026-07-01 09:00:00');
INSERT INTO `organizations` VALUES (4,'Women in Tech PUP','WIT','Community for women in computing','2026-07-01 09:00:00');
INSERT INTO `organizations` VALUES (5,'PUP Debate Society','PDS','Parliamentary debate and public speaking','2026-08-01 09:00:00');
/*!40000 ALTER TABLE `organizations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `payments`
--

DROP TABLE IF EXISTS `payments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `payments` (
  `payment_id` int unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` int unsigned NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `method` enum('card','gcash','cash') NOT NULL,
  `status` enum('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
  `transaction_ref` varchar(100) DEFAULT NULL,
  `paid_at` datetime DEFAULT NULL,
  PRIMARY KEY (`payment_id`),
  UNIQUE KEY `uq_payments_booking` (`booking_id`),
  UNIQUE KEY `uq_payments_ref` (`transaction_ref`),
  CONSTRAINT `fk_payments_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`booking_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_payments_amount` CHECK ((`amount` >= 0)),
  CONSTRAINT `chk_payments_paid_at` CHECK (((`status` <> _latin1'paid') or (`paid_at` is not null)))
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payments`
--

LOCK TABLES `payments` WRITE;
/*!40000 ALTER TABLE `payments` DISABLE KEYS */;
INSERT INTO `payments` VALUES (1,1,100.00,'gcash','paid','GC-2026081500001','2026-08-15 18:02:00');
INSERT INTO `payments` VALUES (2,2,100.00,'gcash','paid','GC-2026081500002','2026-08-15 19:31:00');
INSERT INTO `payments` VALUES (3,3,50.00,'cash','paid','CA-2026082200001','2026-08-22 17:30:00');
INSERT INTO `payments` VALUES (4,7,120.00,'card','paid','CD-2026100100001','2026-10-01 10:01:00');
INSERT INTO `payments` VALUES (5,8,240.00,'gcash','paid','GC-2026100200001','2026-10-02 08:46:00');
INSERT INTO `payments` VALUES (6,9,240.00,'cash','paid','CA-2026120500001','2026-12-05 16:00:00');
INSERT INTO `payments` VALUES (7,10,240.00,'gcash','paid','GC-2026112800001','2026-11-28 17:31:00');
INSERT INTO `payments` VALUES (8,11,500.00,'card','paid','CD-2026112900001','2026-11-29 20:02:00');
INSERT INTO `payments` VALUES (9,12,80.00,'gcash','refunded','GC-2026113000001','2026-11-30 21:01:00');
INSERT INTO `payments` VALUES (10,13,100.00,'card','refunded','CD-2026110100001','2026-11-01 09:02:00');
INSERT INTO `payments` VALUES (11,14,800.00,'gcash','paid','GC-2026120200001','2026-12-02 09:01:00');
INSERT INTO `payments` VALUES (12,15,250.00,'card','refunded','CD-2026120300001','2026-12-03 15:31:00');
INSERT INTO `payments` VALUES (14,18,700.00,'gcash','paid','GC-2026120600001','2026-12-06 19:41:00');
INSERT INTO `payments` VALUES (15,19,200.00,'card','paid','CD-2026120800001','2026-12-08 10:01:00');
INSERT INTO `payments` VALUES (16,21,300.00,'gcash','paid','GC-2026121400001','2026-12-14 22:17:35');
INSERT INTO `payments` VALUES (17,22,300.00,'card','paid','CD-2026121400001','2026-12-14 22:17:35');
INSERT INTO `payments` VALUES (18,16,150.00,'gcash','paid','GC-2026121400002','2026-12-14 22:17:35');
/*!40000 ALTER TABLE `payments` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_payments_after_insert` AFTER INSERT ON `payments` FOR EACH ROW BEGIN
  INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
  VALUES ('payments', NEW.payment_id, 'INSERT', NULL,
          CONCAT('booking=', NEW.booking_id, ' amount=', NEW.amount, ' ', NEW.method, ' ', NEW.status), CURRENT_USER());
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_payments_after_update` AFTER UPDATE ON `payments` FOR EACH ROW BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('payments', NEW.payment_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `reviews`
--

DROP TABLE IF EXISTS `reviews`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `reviews` (
  `review_id` int unsigned NOT NULL AUTO_INCREMENT,
  `user_id` int unsigned NOT NULL,
  `event_id` int unsigned NOT NULL,
  `rating` tinyint unsigned NOT NULL,
  `comment` text,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`review_id`),
  UNIQUE KEY `uq_reviews_user_event` (`user_id`,`event_id`),
  KEY `fk_reviews_event` (`event_id`),
  CONSTRAINT `fk_reviews_event` FOREIGN KEY (`event_id`) REFERENCES `events` (`event_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_reviews_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_reviews_rating` CHECK ((`rating` between 1 and 5))
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reviews`
--

LOCK TABLES `reviews` WRITE;
/*!40000 ALTER TABLE `reviews` DISABLE KEYS */;
INSERT INTO `reviews` VALUES (1,2,1,5,'Best way to start the semester!','2026-08-23 09:00:00');
INSERT INTO `reviews` VALUES (2,3,1,4,'Fun night, the lines were a bit long.','2026-08-23 10:30:00');
INSERT INTO `reviews` VALUES (3,2,2,5,'Clear and practical, I made my first prototype.','2026-09-13 08:00:00');
INSERT INTO `reviews` VALUES (4,7,2,4,'Lab was full but the speaker was great.','2026-09-13 12:00:00');
INSERT INTO `reviews` VALUES (5,11,3,5,'Inspiring panel, very relatable stories.','2026-10-09 09:00:00');
INSERT INTO `reviews` VALUES (6,2,3,4,NULL,'2026-10-09 20:00:00');
INSERT INTO `reviews` VALUES (7,3,4,5,'Paskuhan never disappoints.','2026-12-06 09:00:00');
INSERT INTO `reviews` VALUES (8,6,4,3,'Great show, sound system needs work.','2026-12-06 11:00:00');
/*!40000 ALTER TABLE `reviews` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_reviews_before_insert` BEFORE INSERT ON `reviews` FOR EACH ROW BEGIN
  IF NOT EXISTS (
      SELECT 1
      FROM bookings b
      JOIN booking_items bi ON bi.booking_id = b.booking_id
      JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
      WHERE b.user_id = NEW.user_id AND t.event_id = NEW.event_id AND b.status = 'confirmed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only attendees with a confirmed booking can review this event';
  END IF;

  IF (SELECT end_time FROM events WHERE event_id = NEW.event_id) > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reviews open after the event ends';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `ticket_types`
--

DROP TABLE IF EXISTS `ticket_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ticket_types` (
  `ticket_type_id` int unsigned NOT NULL AUTO_INCREMENT,
  `event_id` int unsigned NOT NULL,
  `name` varchar(50) NOT NULL,
  `price` decimal(10,2) NOT NULL,
  `quantity` int unsigned NOT NULL,
  `sales_start` datetime NOT NULL,
  `sales_end` datetime NOT NULL,
  PRIMARY KEY (`ticket_type_id`),
  UNIQUE KEY `uq_tt_event_name` (`event_id`,`name`),
  CONSTRAINT `fk_tt_event` FOREIGN KEY (`event_id`) REFERENCES `events` (`event_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_tt_price` CHECK ((`price` >= 0)),
  CONSTRAINT `chk_tt_quantity` CHECK ((`quantity` > 0)),
  CONSTRAINT `chk_tt_window` CHECK ((`sales_end` > `sales_start`))
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `ticket_types`
--

LOCK TABLES `ticket_types` WRITE;
/*!40000 ALTER TABLE `ticket_types` DISABLE KEYS */;
INSERT INTO `ticket_types` VALUES (1,1,'General',50.00,300,'2026-07-23 00:00:00','2026-08-22 18:00:00');
INSERT INTO `ticket_types` VALUES (2,2,'Student',0.00,40,'2026-08-13 00:00:00','2026-09-12 13:00:00');
INSERT INTO `ticket_types` VALUES (3,3,'Regular',120.00,300,'2026-09-08 00:00:00','2026-10-08 10:00:00');
INSERT INTO `ticket_types` VALUES (4,4,'General',80.00,450,'2026-11-05 00:00:00','2026-12-05 17:00:00');
INSERT INTO `ticket_types` VALUES (5,4,'VIP',250.00,50,'2026-11-05 00:00:00','2026-12-05 17:00:00');
INSERT INTO `ticket_types` VALUES (6,5,'Delegate',100.00,60,'2026-10-20 00:00:00','2026-11-19 23:59:00');
INSERT INTO `ticket_types` VALUES (7,6,'Student',150.00,200,'2026-12-01 00:00:00','2027-02-09 23:59:00');
INSERT INTO `ticket_types` VALUES (8,6,'Regular',250.00,80,'2026-12-01 00:00:00','2027-02-09 23:59:00');
INSERT INTO `ticket_types` VALUES (9,6,'VIP',500.00,20,'2026-12-01 00:00:00','2027-02-09 23:59:00');
INSERT INTO `ticket_types` VALUES (10,7,'Student',0.00,40,'2026-12-01 00:00:00','2027-01-19 23:59:00');
INSERT INTO `ticket_types` VALUES (11,8,'General',100.00,700,'2026-12-01 00:00:00','2027-03-04 23:59:00');
INSERT INTO `ticket_types` VALUES (12,8,'Front Row',300.00,100,'2026-12-01 00:00:00','2027-03-04 23:59:00');
INSERT INTO `ticket_types` VALUES (13,9,'Participant',200.00,100,'2026-12-01 00:00:00','2027-02-15 23:59:00');
INSERT INTO `ticket_types` VALUES (14,9,'Mentor',0.00,20,'2026-12-01 00:00:00','2027-02-15 23:59:00');
INSERT INTO `ticket_types` VALUES (15,10,'Student',50.00,120,'2026-12-15 00:00:00','2027-03-11 23:59:00');
/*!40000 ALTER TABLE `ticket_types` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_ticket_types_before_insert` BEFORE INSERT ON `ticket_types` FOR EACH ROW BEGIN
  DECLARE v_capacity INT;
  DECLARE v_allocated INT;

  SELECT v.capacity INTO v_capacity
  FROM events e JOIN venues v ON v.venue_id = e.venue_id
  WHERE e.event_id = NEW.event_id;

  SELECT COALESCE(SUM(quantity), 0) INTO v_allocated
  FROM ticket_types WHERE event_id = NEW.event_id;

  IF v_allocated + NEW.quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Total ticket quantity exceeds the venue capacity';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_ticket_types_before_update` BEFORE UPDATE ON `ticket_types` FOR EACH ROW BEGIN
  IF NEW.quantity < OLD.quantity THEN
    IF NEW.quantity < (SELECT COALESCE(SUM(bi.quantity), 0)
                       FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id
                       WHERE bi.ticket_type_id = OLD.ticket_type_id AND b.status <> 'cancelled') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity cannot be lower than tickets already sold';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `user_id` int unsigned NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `email` varchar(120) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` enum('attendee','organizer','admin') NOT NULL DEFAULT 'attendee',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `uq_users_email` (`email`),
  CONSTRAINT `chk_users_email` CHECK ((`email` like _latin1'%_@_%._%'))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'Carla','Reyes','carla.reyes@iskolarngbayan.pup.edu.ph','$2b$10$Qe7Nf0yJm3k2s9Q1oV6xUeYh3m4K8zZp1cR5tW7aL2bN9dF0gH1i','organizer','2026-07-01 09:00:00');
INSERT INTO `users` VALUES (2,'Ana','Cruz','ana.cruz@iskolarngbayan.pup.edu.ph','$2b$10$Zz9Yy8Xx7Ww6Vv5Uu4Tt3eYh6m2K8zZp1cR5tW7aL2bN9dF0gH9z','attendee','2026-07-03 10:15:00');
INSERT INTO `users` VALUES (3,'Ben','Lim','ben.lim@iskolarngbayan.pup.edu.ph','$2b$10$T1uWq5Er8Ty2Ui4Op6As8dYh6m2K8zZp1cR5tW7aL2bN9dF0gH3k','attendee','2026-07-03 11:20:00');
INSERT INTO `users` VALUES (4,'Miguel','Santos','miguel.santos@iskolarngbayan.pup.edu.ph','$2b$10$Y3hJk6Lz9Xc2Vb5Nm8Qw1eYh6m2K8zZp1cR5tW7aL2bN9dF0gH4l','organizer','2026-07-05 08:30:00');
INSERT INTO `users` VALUES (5,'Bea','Villanueva','bea.villanueva@iskolarngbayan.pup.edu.ph','$2b$10$U7iOp0As3Df6Gh9Jk2Lz5xYh6m2K8zZp1cR5tW7aL2bN9dF0gH5m','attendee','2026-07-10 13:45:00');
INSERT INTO `users` VALUES (6,'Paolo','Garcia','paolo.garcia@iskolarngbayan.pup.edu.ph','$2b$10$I9oPa2Sd5Fg8Hj1Kl4Zx7cYh6m2K8zZp1cR5tW7aL2bN9dF0gH6n','attendee','2026-07-12 16:00:00');
INSERT INTO `users` VALUES (7,'Jasmine','Mendoza','jasmine.mendoza@iskolarngbayan.pup.edu.ph','$2b$10$O1pAs4Df7Gh0Jk3Lz6Xc9vYh6m2K8zZp1cR5tW7aL2bN9dF0gH7o','attendee','2026-08-01 09:10:00');
INSERT INTO `users` VALUES (8,'Rafael','Bautista','rafael.bautista@iskolarngbayan.pup.edu.ph','$2b$10$P2aSd5Fg8Hj1Kl4Zx7Cv0bYh6m2K8zZp1cR5tW7aL2bN9dF0gH8p','attendee','2026-08-02 10:05:00');
INSERT INTO `users` VALUES (9,'Lea','Navarro','lea.navarro@iskolarngbayan.pup.edu.ph','$2b$10$A3sDf6Gh9Jk2Lz5Xc8Vb1nYh6m2K8zZp1cR5tW7aL2bN9dF0gH9q','organizer','2026-08-04 14:30:00');
INSERT INTO `users` VALUES (10,'Kevin','Aquino','kevin.aquino@iskolarngbayan.pup.edu.ph','$2b$10$S4dFg7Hj0Kl3Zx6Cv9Bn2mYh6m2K8zZp1cR5tW7aL2bN9dF0gH0r','attendee','2026-08-15 15:20:00');
INSERT INTO `users` VALUES (11,'Trisha','Ramos','trisha.ramos@iskolarngbayan.pup.edu.ph','$2b$10$D5fGh8Jk1Lz4Xc7Vb0Nm3qYh6m2K8zZp1cR5tW7aL2bN9dF0gH1s','attendee','2026-09-01 08:00:00');
INSERT INTO `users` VALUES (12,'Admin','SEVS','sevs.admin@pup.edu.ph','$2b$10$F6gHj9Kl2Zx5Cv8Bn1Mq4wYh6m2K8zZp1cR5tW7aL2bN9dF0gH2t','admin','2026-07-01 08:00:00');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50003 TRIGGER `trg_users_after_update` AFTER UPDATE ON `users` FOR EACH ROW BEGIN
  IF NEW.password_hash <> OLD.password_hash THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('users', NEW.user_id, 'UPDATE', 'password_hash', 'password changed', CURRENT_USER());
  END IF;
  IF NEW.role <> OLD.role THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('users', NEW.user_id, 'UPDATE', CONCAT('role=', OLD.role), CONCAT('role=', NEW.role), CURRENT_USER());
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Temporary view structure for view `v_booking_summary`
--

DROP TABLE IF EXISTS `v_booking_summary`;
/*!50001 DROP VIEW IF EXISTS `v_booking_summary`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_booking_summary` AS SELECT 
 1 AS `booking_id`,
 1 AS `user_id`,
 1 AS `attendee`,
 1 AS `event_title`,
 1 AS `start_time`,
 1 AS `booking_status`,
 1 AS `tickets`,
 1 AS `total_amount`,
 1 AS `payment_status`,
 1 AS `payment_method`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_event_catalog`
--

DROP TABLE IF EXISTS `v_event_catalog`;
/*!50001 DROP VIEW IF EXISTS `v_event_catalog`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_event_catalog` AS SELECT 
 1 AS `event_id`,
 1 AS `title`,
 1 AS `organization`,
 1 AS `category`,
 1 AS `venue`,
 1 AS `building`,
 1 AS `start_time`,
 1 AS `end_time`,
 1 AS `price_from`,
 1 AS `total_seats`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_event_sales_report`
--

DROP TABLE IF EXISTS `v_event_sales_report`;
/*!50001 DROP VIEW IF EXISTS `v_event_sales_report`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_event_sales_report` AS SELECT 
 1 AS `event_id`,
 1 AS `title`,
 1 AS `organization`,
 1 AS `status`,
 1 AS `confirmed_bookings`,
 1 AS `tickets_sold`,
 1 AS `gross_revenue`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_ticket_availability`
--

DROP TABLE IF EXISTS `v_ticket_availability`;
/*!50001 DROP VIEW IF EXISTS `v_ticket_availability`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_ticket_availability` AS SELECT 
 1 AS `ticket_type_id`,
 1 AS `event_id`,
 1 AS `event_title`,
 1 AS `ticket_type`,
 1 AS `price`,
 1 AS `total_seats`,
 1 AS `sold`,
 1 AS `remaining`,
 1 AS `sales_start`,
 1 AS `sales_end`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_user_directory`
--

DROP TABLE IF EXISTS `v_user_directory`;
/*!50001 DROP VIEW IF EXISTS `v_user_directory`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_user_directory` AS SELECT 
 1 AS `user_id`,
 1 AS `full_name`,
 1 AS `email`,
 1 AS `role`,
 1 AS `created_at`*/;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `venues`
--

DROP TABLE IF EXISTS `venues`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `venues` (
  `venue_id` int unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL,
  `building` varchar(100) NOT NULL,
  `room` varchar(20) DEFAULT NULL,
  `capacity` int unsigned NOT NULL,
  PRIMARY KEY (`venue_id`),
  UNIQUE KEY `uq_venues_name` (`name`),
  CONSTRAINT `chk_venues_capacity` CHECK ((`capacity` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `venues`
--

LOCK TABLES `venues` WRITE;
/*!40000 ALTER TABLE `venues` DISABLE KEYS */;
INSERT INTO `venues` VALUES (1,'Main Hall','Student Center',NULL,300);
INSERT INTO `venues` VALUES (2,'Lab 204','Engineering Building','204',40);
INSERT INTO `venues` VALUES (3,'Bulwagang Balagtas','Main Building',NULL,500);
INSERT INTO `venues` VALUES (4,'CCIS AVR','College of Computer and Information Sciences','AVR',120);
INSERT INTO `venues` VALUES (5,'Freedom Park Stage','Open Grounds',NULL,800);
INSERT INTO `venues` VALUES (6,'Seminar Room 3','Main Building','S-301',60);
/*!40000 ALTER TABLE `venues` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping events for database 'campus_events'
--

--
-- Dumping routines for database 'campus_events'
--
/*!50003 DROP FUNCTION IF EXISTS `fn_seats_remaining` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE FUNCTION `fn_seats_remaining`(p_ticket_type_id INT UNSIGNED) RETURNS int
    READS SQL DATA
BEGIN
  DECLARE v_total INT DEFAULT NULL;
  DECLARE v_sold  INT DEFAULT 0;

  SELECT quantity INTO v_total FROM ticket_types WHERE ticket_type_id = p_ticket_type_id;
  IF v_total IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi
  JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = p_ticket_type_id AND b.status <> 'cancelled';

  RETURN v_total - v_sold;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_book_tickets` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_book_tickets`(
  IN  p_user_id        INT UNSIGNED,
  IN  p_ticket_type_id INT UNSIGNED,
  IN  p_quantity       INT UNSIGNED,
  OUT p_booking_id     INT UNSIGNED)
BEGIN
  DECLARE v_price      DECIMAL(10,2);
  DECLARE v_capacity   INT;
  DECLARE v_sold       INT;
  DECLARE v_start      DATETIME;
  DECLARE v_end        DATETIME;
  DECLARE v_status     VARCHAR(20);

  
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_booking_id = NULL;
    RESIGNAL;
  END;

  IF p_quantity IS NULL OR p_quantity < 1 OR p_quantity > 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity must be between 1 and 10 per booking';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown user';
  END IF;

  START TRANSACTION;

  
  
  SELECT t.price, t.quantity, t.sales_start, t.sales_end, e.status
    INTO v_price, v_capacity, v_start, v_end, v_status
  FROM ticket_types t
  JOIN events e ON e.event_id = t.event_id
  WHERE t.ticket_type_id = p_ticket_type_id
  FOR UPDATE;

  IF v_price IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown ticket type';
  END IF;
  IF v_status <> 'published' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event is not open for booking';
  END IF;
  IF NOW() NOT BETWEEN v_start AND v_end THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tickets are not on sale right now';
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi
  JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = p_ticket_type_id AND b.status <> 'cancelled';

  IF v_sold + p_quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough seats left for this ticket type';
  END IF;

  INSERT INTO bookings (user_id, status) VALUES (p_user_id, 'pending');
  SET p_booking_id = LAST_INSERT_ID();

  
  INSERT INTO booking_items (booking_id, ticket_type_id, quantity, unit_price)
  VALUES (p_booking_id, p_ticket_type_id, p_quantity, v_price);

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_cancel_booking` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_cancel_booking`(IN p_booking_id INT UNSIGNED)
BEGIN
  DECLARE v_status     VARCHAR(20);
  DECLARE v_event_time DATETIME;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  
  SELECT status INTO v_status FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  SELECT MIN(e.start_time) INTO v_event_time
  FROM booking_items bi
  JOIN ticket_types t ON t.ticket_type_id = bi.ticket_type_id
  JOIN events e       ON e.event_id = t.event_id
  WHERE bi.booking_id = p_booking_id;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown booking';
  END IF;
  IF v_status = 'cancelled' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking is already cancelled';
  END IF;
  IF v_event_time <= NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot cancel after the event has started';
  END IF;

  UPDATE bookings SET status = 'cancelled' WHERE booking_id = p_booking_id;
  UPDATE payments SET status = 'refunded'  WHERE booking_id = p_booking_id AND status = 'paid';

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_organization_report` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_organization_report`(IN p_organization_id INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM organizations WHERE organization_id = p_organization_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown organization';
  END IF;

  SELECT e.event_id, e.title, e.start_time, e.status,
         COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity END), 0)                 AS tickets_sold,
         COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity * bi.unit_price END), 0) AS revenue,
         (SELECT ROUND(AVG(r.rating), 1) FROM reviews r WHERE r.event_id = e.event_id)           AS avg_rating
  FROM events e
  LEFT JOIN ticket_types t   ON t.event_id = e.event_id
  LEFT JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
  LEFT JOIN bookings b       ON b.booking_id = bi.booking_id
  WHERE e.organization_id = p_organization_id
  GROUP BY e.event_id, e.title, e.start_time, e.status
  ORDER BY e.start_time;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_process_payment` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = latin1 */ ;
/*!50003 SET character_set_results = latin1 */ ;
/*!50003 SET collation_connection  = latin1_swedish_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE PROCEDURE `sp_process_payment`(
  IN p_booking_id      INT UNSIGNED,
  IN p_method          VARCHAR(10),
  IN p_transaction_ref VARCHAR(100))
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_amount DECIMAL(10,2);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_method NOT IN ('card','gcash','cash') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment method must be card, gcash or cash';
  END IF;

  START TRANSACTION;

  SELECT status INTO v_status FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown booking';
  END IF;
  IF v_status <> 'pending' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only pending bookings can be paid';
  END IF;

  SELECT SUM(quantity * unit_price) INTO v_amount
  FROM booking_items WHERE booking_id = p_booking_id;

  
  DELETE FROM payments WHERE booking_id = p_booking_id AND status = 'failed';

  INSERT INTO payments (booking_id, amount, method, status, transaction_ref, paid_at)
  VALUES (p_booking_id, v_amount, p_method, 'paid', p_transaction_ref, NOW());

  UPDATE bookings SET status = 'confirmed' WHERE booking_id = p_booking_id;

  COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Current Database: `campus_events`
--

USE `campus_events`;

--
-- Final view structure for view `v_booking_summary`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_summary`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = latin1 */;
/*!50001 SET character_set_results     = latin1 */;
/*!50001 SET collation_connection      = latin1_swedish_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50001 VIEW `v_booking_summary` AS select `b`.`booking_id` AS `booking_id`,`b`.`user_id` AS `user_id`,concat(`u`.`first_name`,' ',`u`.`last_name`) AS `attendee`,`e`.`title` AS `event_title`,`e`.`start_time` AS `start_time`,`b`.`status` AS `booking_status`,sum(`bi`.`quantity`) AS `tickets`,sum((`bi`.`quantity` * `bi`.`unit_price`)) AS `total_amount`,coalesce(`p`.`status`,'unpaid') AS `payment_status`,`p`.`method` AS `payment_method` from (((((`bookings` `b` join `users` `u` on((`u`.`user_id` = `b`.`user_id`))) join `booking_items` `bi` on((`bi`.`booking_id` = `b`.`booking_id`))) join `ticket_types` `t` on((`t`.`ticket_type_id` = `bi`.`ticket_type_id`))) join `events` `e` on((`e`.`event_id` = `t`.`event_id`))) left join `payments` `p` on((`p`.`booking_id` = `b`.`booking_id`))) group by `b`.`booking_id`,`b`.`user_id`,`u`.`first_name`,`u`.`last_name`,`e`.`title`,`e`.`start_time`,`b`.`status`,`p`.`status`,`p`.`method` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_event_catalog`
--

/*!50001 DROP VIEW IF EXISTS `v_event_catalog`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = latin1 */;
/*!50001 SET character_set_results     = latin1 */;
/*!50001 SET collation_connection      = latin1_swedish_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50001 VIEW `v_event_catalog` AS select `e`.`event_id` AS `event_id`,`e`.`title` AS `title`,`o`.`short_name` AS `organization`,`c`.`name` AS `category`,`v`.`name` AS `venue`,`v`.`building` AS `building`,`e`.`start_time` AS `start_time`,`e`.`end_time` AS `end_time`,min(`t`.`price`) AS `price_from`,sum(`t`.`quantity`) AS `total_seats` from ((((`events` `e` join `organizations` `o` on((`o`.`organization_id` = `e`.`organization_id`))) join `categories` `c` on((`c`.`category_id` = `e`.`category_id`))) join `venues` `v` on((`v`.`venue_id` = `e`.`venue_id`))) left join `ticket_types` `t` on((`t`.`event_id` = `e`.`event_id`))) where (`e`.`status` = 'published') group by `e`.`event_id`,`e`.`title`,`o`.`short_name`,`c`.`name`,`v`.`name`,`v`.`building`,`e`.`start_time`,`e`.`end_time` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_event_sales_report`
--

/*!50001 DROP VIEW IF EXISTS `v_event_sales_report`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = latin1 */;
/*!50001 SET character_set_results     = latin1 */;
/*!50001 SET collation_connection      = latin1_swedish_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50001 VIEW `v_event_sales_report` AS select `e`.`event_id` AS `event_id`,`e`.`title` AS `title`,`o`.`name` AS `organization`,`e`.`status` AS `status`,count(distinct (case when (`b`.`status` = 'confirmed') then `b`.`booking_id` end)) AS `confirmed_bookings`,coalesce(sum((case when (`b`.`status` = 'confirmed') then `bi`.`quantity` end)),0) AS `tickets_sold`,coalesce(sum((case when (`b`.`status` = 'confirmed') then (`bi`.`quantity` * `bi`.`unit_price`) end)),0.00) AS `gross_revenue` from ((((`events` `e` join `organizations` `o` on((`o`.`organization_id` = `e`.`organization_id`))) left join `ticket_types` `t` on((`t`.`event_id` = `e`.`event_id`))) left join `booking_items` `bi` on((`bi`.`ticket_type_id` = `t`.`ticket_type_id`))) left join `bookings` `b` on((`b`.`booking_id` = `bi`.`booking_id`))) group by `e`.`event_id`,`e`.`title`,`o`.`name`,`e`.`status` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_ticket_availability`
--

/*!50001 DROP VIEW IF EXISTS `v_ticket_availability`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = latin1 */;
/*!50001 SET character_set_results     = latin1 */;
/*!50001 SET collation_connection      = latin1_swedish_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50001 VIEW `v_ticket_availability` AS select `t`.`ticket_type_id` AS `ticket_type_id`,`t`.`event_id` AS `event_id`,`e`.`title` AS `event_title`,`t`.`name` AS `ticket_type`,`t`.`price` AS `price`,`t`.`quantity` AS `total_seats`,coalesce(sum((case when (`b`.`status` <> 'cancelled') then `bi`.`quantity` end)),0) AS `sold`,(`t`.`quantity` - coalesce(sum((case when (`b`.`status` <> 'cancelled') then `bi`.`quantity` end)),0)) AS `remaining`,`t`.`sales_start` AS `sales_start`,`t`.`sales_end` AS `sales_end` from (((`ticket_types` `t` join `events` `e` on((`e`.`event_id` = `t`.`event_id`))) left join `booking_items` `bi` on((`bi`.`ticket_type_id` = `t`.`ticket_type_id`))) left join `bookings` `b` on((`b`.`booking_id` = `bi`.`booking_id`))) group by `t`.`ticket_type_id`,`t`.`event_id`,`e`.`title`,`t`.`name`,`t`.`price`,`t`.`quantity`,`t`.`sales_start`,`t`.`sales_end` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_user_directory`
--

/*!50001 DROP VIEW IF EXISTS `v_user_directory`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = latin1 */;
/*!50001 SET character_set_results     = latin1 */;
/*!50001 SET collation_connection      = latin1_swedish_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50001 VIEW `v_user_directory` AS select `users`.`user_id` AS `user_id`,concat(`users`.`first_name`,' ',`users`.`last_name`) AS `full_name`,`users`.`email` AS `email`,`users`.`role` AS `role`,`users`.`created_at` AS `created_at` from `users` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-14 22:17:48

-- =====================================================================
--  Security: least-privilege accounts for the SEVS web app (run as root)
-- =====================================================================
CREATE ROLE IF NOT EXISTS 'sevs_app', 'sevs_report';
-- The web app books and pays only through the stored procedures and reads the views.
GRANT SELECT ON campus_events.v_event_catalog       TO 'sevs_app';
GRANT SELECT ON campus_events.v_ticket_availability TO 'sevs_app';
GRANT SELECT ON campus_events.v_booking_summary     TO 'sevs_app';
GRANT SELECT ON campus_events.v_user_directory      TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_book_tickets    TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_process_payment TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_cancel_booking  TO 'sevs_app';
-- Organizers' dashboard: reporting only.
GRANT SELECT ON campus_events.v_event_sales_report TO 'sevs_report';
GRANT EXECUTE ON PROCEDURE campus_events.sp_organization_report TO 'sevs_report';

CREATE USER IF NOT EXISTS 'sevs_web'@'localhost' IDENTIFIED BY 'ChangeMe!2026';
GRANT 'sevs_app' TO 'sevs_web'@'localhost';
SET DEFAULT ROLE 'sevs_app' TO 'sevs_web'@'localhost';

-- =====================================================================
--  Quick test after restore (copy and run these lines)
-- =====================================================================
-- USE campus_events;
-- SELECT * FROM v_event_catalog;
-- SELECT * FROM v_ticket_availability WHERE event_id = 6;
-- CALL sp_book_tickets(3, 7, 2, @id);  SELECT @id;
-- CALL sp_process_payment(@id, 'gcash', 'GC-TEST-0001');
-- CALL sp_organization_report(1);
-- SELECT * FROM audit_log ORDER BY audit_id DESC;
-- CALL sp_book_tickets(2, 9, 25, @id);   -- error: quantity must be 1..10
-- INSERT INTO reviews (user_id, event_id, rating) VALUES (10, 6, 5);  -- error: trigger
