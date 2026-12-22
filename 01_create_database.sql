/* ======================================================================
   1. DATABASE DESIGN
   ====================================================================== */

-- 1.1 Create the database -------------------------------------------------
USE master;
GO

IF DB_ID('MediStore_Project') IS NOT NULL
BEGIN
    ALTER DATABASE MediStore_Project SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MediStore_Project;
END;
GO

CREATE DATABASE MediStore_Project;
GO

USE MediStore_Project;
GO

SELECT DB_NAME() AS CurrentDatabase;
GO
