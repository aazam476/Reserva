CREATE DATABASE IF NOT EXISTS `train_reservation`;

USE `train_reservation`;

DROP TABLE IF EXISTS `Question`;
DROP TABLE IF EXISTS `Reservation`;
DROP TABLE IF EXISTS `TicketDiscount`;
DROP TABLE IF EXISTS `Stop`;
DROP TABLE IF EXISTS `Schedule`;
DROP TABLE IF EXISTS `TransitLine`;
DROP TABLE IF EXISTS `Train`;
DROP TABLE IF EXISTS `Station`;
DROP TABLE IF EXISTS `Employee`;
DROP TABLE IF EXISTS `Customer`;
DROP TABLE IF EXISTS `User`;

CREATE TABLE `User` (
                        `username`  varchar(50)  NOT NULL,
                        `password`  varchar(255) NOT NULL,
                        `firstname` varchar(50)  NOT NULL,
                        `lastname`  varchar(50)  NOT NULL,
                        `email`     varchar(100) DEFAULT NULL,
                        `ssn`       char(9)      DEFAULT NULL,
                        `type`      enum('a','e','u') NOT NULL DEFAULT 'u',
                        PRIMARY KEY (`username`),
                        UNIQUE KEY `uq_user_email` (`email`),
                        UNIQUE KEY `uq_user_ssn` (`ssn`),
                        KEY `idx_user_type` (`type`),
                        CONSTRAINT `chk_user_customer_email` CHECK (`type` <> 'u' OR `email` IS NOT NULL),
                        CONSTRAINT `chk_user_employee_ssn`   CHECK (`type` = 'u'  OR `ssn`   IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Station` (
                           `station_id` int          NOT NULL AUTO_INCREMENT,
                           `name`       varchar(100) NOT NULL,
                           `city`       varchar(50)  NOT NULL,
                           `state`      varchar(50)  NOT NULL,
                           PRIMARY KEY (`station_id`),
                           UNIQUE KEY `uq_station_name_city` (`name`,`city`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Train` (
                         `train_id` int NOT NULL,
                         PRIMARY KEY (`train_id`),
                         CONSTRAINT `chk_train_id_four_digits` CHECK (`train_id` BETWEEN 1000 AND 9999)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `TransitLine` (
                               `transit_line_id`   int           NOT NULL AUTO_INCREMENT,
                               `line_name`         varchar(100)  NOT NULL,
                               `origin_station_id` int           NOT NULL,
                               `dest_station_id`   int           NOT NULL,
                               `base_fare`         decimal(10,2) NOT NULL,
                               PRIMARY KEY (`transit_line_id`),
                               UNIQUE KEY `uq_transitline_name` (`line_name`),
                               KEY `idx_transitline_origin` (`origin_station_id`),
                               KEY `idx_transitline_dest` (`dest_station_id`),
                               CONSTRAINT `fk_transitline_origin` FOREIGN KEY (`origin_station_id`) REFERENCES `Station` (`station_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
                               CONSTRAINT `fk_transitline_dest`   FOREIGN KEY (`dest_station_id`)   REFERENCES `Station` (`station_id`) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Schedule` (
                            `schedule_id`        int      NOT NULL AUTO_INCREMENT,
                            `train_id`           int      NOT NULL,
                            `transit_line_id`    int      NOT NULL,
                            `origin_station_id`  int      NOT NULL,
                            `dest_station_id`    int      NOT NULL,
                            `departure_datetime` datetime NOT NULL,
                            `arrival_datetime`   datetime NOT NULL,
                            `travel_time`        time GENERATED ALWAYS AS (TIMEDIFF(`arrival_datetime`,`departure_datetime`)) VIRTUAL,
                            PRIMARY KEY (`schedule_id`),
                            KEY `idx_schedule_train` (`train_id`),
                            KEY `idx_schedule_transitline` (`transit_line_id`),
                            KEY `idx_schedule_origin` (`origin_station_id`),
                            KEY `idx_schedule_dest` (`dest_station_id`),
                            KEY `idx_schedule_departure` (`departure_datetime`),
                            KEY `idx_schedule_arrival` (`arrival_datetime`),
                            CONSTRAINT `fk_schedule_train`       FOREIGN KEY (`train_id`)        REFERENCES `Train` (`train_id`)             ON UPDATE CASCADE ON DELETE RESTRICT,
                            CONSTRAINT `fk_schedule_transitline` FOREIGN KEY (`transit_line_id`) REFERENCES `TransitLine` (`transit_line_id`) ON UPDATE CASCADE ON DELETE RESTRICT,
                            CONSTRAINT `fk_schedule_origin`      FOREIGN KEY (`origin_station_id`) REFERENCES `Station` (`station_id`)       ON UPDATE CASCADE ON DELETE RESTRICT,
                            CONSTRAINT `fk_schedule_dest`        FOREIGN KEY (`dest_station_id`)   REFERENCES `Station` (`station_id`)       ON UPDATE CASCADE ON DELETE RESTRICT,
                            CONSTRAINT `chk_schedule_times` CHECK (`arrival_datetime` > `departure_datetime`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Stop` (
                        `schedule_id`        int      NOT NULL,
                        `station_id`         int      NOT NULL,
                        `stop_order`         int      NOT NULL,
                        `arrival_datetime`   datetime DEFAULT NULL,
                        `departure_datetime` datetime DEFAULT NULL,
                        PRIMARY KEY (`schedule_id`,`station_id`),
                        UNIQUE KEY `uq_stop_order` (`schedule_id`,`stop_order`),
                        KEY `idx_stop_station` (`station_id`),
                        CONSTRAINT `fk_stop_schedule` FOREIGN KEY (`schedule_id`) REFERENCES `Schedule` (`schedule_id`) ON UPDATE CASCADE ON DELETE CASCADE,
                        CONSTRAINT `fk_stop_station`  FOREIGN KEY (`station_id`)  REFERENCES `Station` (`station_id`)   ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `TicketDiscount` (
                                  `ticket_type`      enum('adult','child','senior','disabled') NOT NULL,
                                  `discount_percent` decimal(5,2) NOT NULL,
                                  PRIMARY KEY (`ticket_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Reservation` (
                               `reservation_num`       int           NOT NULL AUTO_INCREMENT,
                               `username`              varchar(50)   NOT NULL,
                               `schedule_id`           int           NOT NULL,
                               `origin_station_id`     int           NOT NULL,
                               `dest_station_id`       int           NOT NULL,
                               `ticket_type`           enum('adult','child','senior','disabled') NOT NULL DEFAULT 'adult',
                               `linked_reservation_num` int          DEFAULT NULL,
                               `status`                enum('active','cancelled') NOT NULL DEFAULT 'active',
                               `reservation_date`      datetime      NOT NULL DEFAULT CURRENT_TIMESTAMP,
                               `total_fare`            decimal(10,2) NOT NULL,
                               PRIMARY KEY (`reservation_num`),
                               UNIQUE KEY `uq_reservation_linked` (`linked_reservation_num`),
                               KEY `idx_reservation_user` (`username`),
                               KEY `idx_reservation_schedule` (`schedule_id`),
                               KEY `idx_reservation_origin` (`origin_station_id`),
                               KEY `idx_reservation_dest` (`dest_station_id`),
                               KEY `idx_reservation_date` (`reservation_date`),
                               KEY `idx_reservation_status` (`status`),
                               CONSTRAINT `fk_reservation_user`     FOREIGN KEY (`username`)               REFERENCES `User` (`username`)             ON UPDATE CASCADE ON DELETE RESTRICT,
                               CONSTRAINT `fk_reservation_schedule` FOREIGN KEY (`schedule_id`)            REFERENCES `Schedule` (`schedule_id`)      ON UPDATE CASCADE ON DELETE RESTRICT,
                               CONSTRAINT `fk_reservation_origin`   FOREIGN KEY (`origin_station_id`)      REFERENCES `Station` (`station_id`)        ON UPDATE CASCADE ON DELETE RESTRICT,
                               CONSTRAINT `fk_reservation_dest`     FOREIGN KEY (`dest_station_id`)        REFERENCES `Station` (`station_id`)        ON UPDATE CASCADE ON DELETE RESTRICT,
                               CONSTRAINT `fk_reservation_linked`   FOREIGN KEY (`linked_reservation_num`) REFERENCES `Reservation` (`reservation_num`) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `Question` (
                            `question_id`       int  NOT NULL AUTO_INCREMENT,
                            `customer_username`  varchar(50) NOT NULL,
                            `rep_username`       varchar(50) DEFAULT NULL,
                            `question_text`      text NOT NULL,
                            `answer_text`        text DEFAULT NULL,
                            `asked_at`           datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
                            PRIMARY KEY (`question_id`),
                            KEY `idx_question_customer` (`customer_username`),
                            KEY `idx_question_rep` (`rep_username`),
                            FULLTEXT KEY `ftx_question_search` (`question_text`,`answer_text`),
                            CONSTRAINT `fk_question_customer` FOREIGN KEY (`customer_username`) REFERENCES `User` (`username`) ON UPDATE CASCADE ON DELETE RESTRICT,
                            CONSTRAINT `fk_question_rep`      FOREIGN KEY (`rep_username`)      REFERENCES `User` (`username`) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `FAQ` (
                       `faq_id`        int NOT NULL AUTO_INCREMENT,
                       `question_text` text NOT NULL,
                       `answer_text`   text NOT NULL,
                       `asked_at`      datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
                       PRIMARY KEY (`faq_id`),
                       FULLTEXT KEY `ftx_faq_search` (`question_text`,`answer_text`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

LOCK TABLES `TicketDiscount` WRITE;
INSERT INTO `TicketDiscount` (`ticket_type`,`discount_percent`) VALUES
                                                                    ('adult',0.00),
                                                                    ('child',25.00),
                                                                    ('senior',35.00),
                                                                    ('disabled',50.00);
UNLOCK TABLES;

LOCK TABLES `User` WRITE;
INSERT INTO `User` (`username`,`password`,`firstname`,`lastname`,`email`,`ssn`,`type`) VALUES
                                                                                           ('admin','admin','System','Administrator',NULL,'000000000','a');
UNLOCK TABLES;