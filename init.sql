CREATE DATABASE IF NOT EXISTS `train_reservation`;

USE `train_reservation`;

DROP TABLE IF EXISTS `Customer`;

CREATE TABLE `Customer` (
  `username` varchar(50) NOT NULL,
  `password` varchar(255) NOT NULL,
  `firstname` varchar(50) NOT NULL,
  `lastname` varchar(50) NOT NULL,
  `email` varchar(100) NOT NULL,
  PRIMARY KEY (`username`)
);

LOCK TABLES `Customer` WRITE;
INSERT INTO `Customer` VALUES ('jdoe','jdoe','John','Doe','jdoe@example.com');
UNLOCK TABLES;
