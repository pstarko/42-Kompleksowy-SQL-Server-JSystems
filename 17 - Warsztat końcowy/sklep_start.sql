-- =====================================================================
-- sklep_start.sql – dane startowe do warsztatu
-- "Zapytania i optymalizacja w SQL Server 2025"
--
-- Uruchomienie (przed warsztatem):
--   SSMS: otwórz plik, połącz się z instancją, naciśnij F5
--   sqlcmd: sqlcmd -S localhost -E -C -i sklep_start.sql
--           (-E = logowanie Windows; dla loginu SQL: -U sa -P <hasło>)
--
-- Skrypt jest powtarzalny: usuwa bazę Sklep i tworzy ją od nowa.
-- Dane są deterministyczne: zamiast RAND() używamy skrótu HASHBYTES
-- z numeru wiersza, więc każdy kursant dostaje identyczne dane.
-- =====================================================================
SET NOCOUNT ON;
USE master;
GO
IF DB_ID(N'Sklep') IS NOT NULL
BEGIN
    ALTER DATABASE Sklep SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Sklep;
END;
GO
CREATE DATABASE Sklep COLLATE Polish_100_CI_AS;   -- polskie sortowanie u każdego kursanta
GO
ALTER DATABASE Sklep SET RECOVERY SIMPLE;
ALTER DATABASE Sklep SET COMPATIBILITY_LEVEL = 170;   -- na SQL Server 2022: 160
GO
USE Sklep;
GO
CREATE SCHEMA sprzedaz;
GO

-- ---------------------------------------------------------------------
-- 1. Kategorie (12) i produkty (400)
--    Produkty 381–400 to nowa kolekcja: jeszcze nikt ich nie kupił.
-- ---------------------------------------------------------------------
CREATE TABLE sprzedaz.kategorie (
    kategoria_id  tinyint      NOT NULL CONSTRAINT PK_kategorie PRIMARY KEY,
    nazwa         nvarchar(50) NOT NULL,
    cena_bazowa   decimal(10,2) NOT NULL
);

INSERT INTO sprzedaz.kategorie (kategoria_id, nazwa, cena_bazowa) VALUES
 (1, N'Laptopy', 3200), (2, N'Smartfony', 1800), (3, N'Monitory', 900),
 (4, N'Słuchawki', 250), (5, N'Drukarki', 700), (6, N'Akcesoria', 60),
 (7, N'Tablety', 1500), (8, N'Smartwatche', 800), (9, N'Aparaty', 2600),
 (10, N'Konsole', 2200), (11, N'Głośniki', 400), (12, N'Dyski', 350);

CREATE TABLE sprzedaz.produkty (
    produkt_id        int           NOT NULL CONSTRAINT PK_produkty PRIMARY KEY,
    kategoria_id      tinyint       NOT NULL
        CONSTRAINT FK_produkty_kategorie REFERENCES sprzedaz.kategorie,
    nazwa             nvarchar(100) NOT NULL,
    cena_katalogowa   decimal(10,2) NOT NULL,
    data_wprowadzenia date          NOT NULL
);

INSERT INTO sprzedaz.produkty (produkt_id, kategoria_id, nazwa, cena_katalogowa, data_wprowadzenia)
SELECT g.value,
       k.kategoria_id,
       CONCAT(CHOOSE(k.kategoria_id, N'Laptop', N'Smartfon', N'Monitor', N'Słuchawki',
                     N'Drukarka', N'Ładowarka', N'Tablet', N'Smartwatch', N'Aparat',
                     N'Konsola', N'Głośnik', N'Dysk'), N' ',
              CHOOSE(1 + h.r1 % 6, N'Pro', N'Lite', N'Max', N'Air', N'Plus', N'Mini'),
              N' ', 100 + g.value),
       CAST(k.cena_bazowa * (50 + h.r2 % 101) / 100.0 AS decimal(10,2)),
       CASE WHEN g.value > 380 THEN DATEADD(day, (g.value - 381) / 2, '2026-11-20')
            ELSE DATEADD(day, h.r3 % 365, '2024-01-01') END
FROM GENERATE_SERIES(1, 400) AS g
CROSS APPLY (SELECT hb = HASHBYTES('SHA2_256', CONCAT('P', g.value))) AS x
CROSS APPLY (SELECT r1 = CAST(SUBSTRING(x.hb, 1, 4) AS bigint),
                    r2 = CAST(SUBSTRING(x.hb, 5, 4) AS bigint),
                    r3 = CAST(SUBSTRING(x.hb, 9, 4) AS bigint)) AS h
JOIN sprzedaz.kategorie AS k ON k.kategoria_id = 1 + (g.value - 1) % 12;

-- ---------------------------------------------------------------------
-- 2. Klienci (20 000)
--    1–500: klienci firmowi (B2B), kupują najczęściej.
--    19 001–20 000: zarejestrowani w listopadzie 2026, bez zamówień.
--    polecajacy_id: kto polecił sklep (NULL = nikt).
-- ---------------------------------------------------------------------
CREATE TABLE sprzedaz.klienci (
    klient_id        int           NOT NULL CONSTRAINT PK_klienci PRIMARY KEY,
    imie             nvarchar(40)  NOT NULL,
    nazwisko         nvarchar(60)  NOT NULL,
    email            varchar(100)  NOT NULL CONSTRAINT UQ_klienci_email UNIQUE,
    miasto           nvarchar(40)  NOT NULL,
    segment          varchar(12)   NOT NULL
        CONSTRAINT CK_klienci_segment CHECK (segment IN ('detaliczny', 'B2B')),
    data_rejestracji date          NOT NULL,
    polecajacy_id    int           NULL
        CONSTRAINT FK_klienci_polecajacy REFERENCES sprzedaz.klienci
);

INSERT INTO sprzedaz.klienci (klient_id, imie, nazwisko, email, miasto, segment,
                              data_rejestracji, polecajacy_id)
SELECT g.value,
       CHOOSE(1 + h.r1 % 10, N'Anna', N'Piotr', N'Katarzyna', N'Tomasz', N'Magdalena',
              N'Marcin', N'Agnieszka', N'Krzysztof', N'Ewa', N'Jakub'),
       CHOOSE(1 + h.r2 % 12, N'Nowak', N'Mazur', N'Kowalczyk', N'Krawczyk', N'Kaczmarek',
              N'Wieczorek', N'Zając', N'Król', N'Wróbel', N'Stępień', N'Dudek', N'Pawlak'),
       CONCAT('klient', g.value, '@example.com'),
       CHOOSE(1 + h.r3 % 8, N'Warszawa', N'Kraków', N'Wrocław', N'Poznań', N'Gdańsk',
              N'Łódź', N'Katowice', N'Lublin'),
       CASE WHEN g.value <= 500 THEN 'B2B' ELSE 'detaliczny' END,
       CASE WHEN g.value <= 19000
            THEN DATEADD(day, (g.value - 1) * 1030 / 19000, '2024-01-01')
            ELSE DATEADD(day, (g.value - 19001) * 30 / 1000, '2026-11-01') END,
       CASE WHEN g.value > 1000 AND h.r4 % 100 < 30
            THEN 1 + h.r5 % (g.value - 1) END
FROM GENERATE_SERIES(1, 20000) AS g
CROSS APPLY (SELECT hb = HASHBYTES('SHA2_256', CONCAT('K', g.value))) AS x
CROSS APPLY (SELECT r1 = CAST(SUBSTRING(x.hb, 1, 4) AS bigint),
                    r2 = CAST(SUBSTRING(x.hb, 5, 4) AS bigint),
                    r3 = CAST(SUBSTRING(x.hb, 9, 4) AS bigint),
                    r4 = CAST(SUBSTRING(x.hb, 13, 4) AS bigint),
                    r5 = CAST(SUBSTRING(x.hb, 17, 4) AS bigint)) AS h;

-- ---------------------------------------------------------------------
-- 3. Zamówienia (200 000), styczeń 2025 – listopad 2026
--    UWAGA: tabela celowo nie ma klucza głównego ani żadnego indeksu.
--    Tak przyszła z migracji starego systemu – naprawimy to w Module 4.
-- ---------------------------------------------------------------------
CREATE TABLE sprzedaz.zamowienia (
    zamowienie_id   int           NOT NULL,
    klient_id       int           NOT NULL,
    data_zamowienia datetime2(0)  NOT NULL,
    kanal           varchar(12)   NOT NULL,   -- www / aplikacja / marketplace
    status          varchar(15)   NOT NULL,   -- zrealizowane / anulowane / zwrot / w realizacji
    wartosc         decimal(12,2) NOT NULL,   -- suma pozycji, liczona niżej
    adres_dostawy   nvarchar(200) NOT NULL
);

INSERT INTO sprzedaz.zamowienia (zamowienie_id, klient_id, data_zamowienia, kanal,
                                 status, wartosc, adres_dostawy)
SELECT ROW_NUMBER() OVER (ORDER BY d.data_zamowienia, g.value),
       k.klient_id,
       d.data_zamowienia,
       CHOOSE(1 + h.r4 % 10, 'www', 'www', 'www', 'www', 'aplikacja', 'aplikacja',
              'aplikacja', 'marketplace', 'marketplace', 'www'),
       CASE WHEN d.data_zamowienia >= '2026-11-28' THEN 'w realizacji'
            WHEN h.r5 % 100 < 6 THEN 'anulowane'
            WHEN h.r5 % 100 < 9 THEN 'zwrot'
            ELSE 'zrealizowane' END,
       0,
       CONCAT(N'ul. ', CHOOSE(1 + h.r6 % 6, N'Długa', N'Polna', N'Leśna', N'Słoneczna',
              N'Krótka', N'Ogrodowa'), N' ', 1 + h.r6 % 120, N', ', k.miasto)
FROM GENERATE_SERIES(1, 200000) AS g
CROSS APPLY (SELECT hb = HASHBYTES('SHA2_256', CONCAT('Z', g.value))) AS x
CROSS APPLY (SELECT r1 = CAST(SUBSTRING(x.hb, 1, 4) AS bigint),
                    r2 = CAST(SUBSTRING(x.hb, 5, 4) AS bigint),
                    r3 = CAST(SUBSTRING(x.hb, 9, 4) AS bigint),
                    r4 = CAST(SUBSTRING(x.hb, 13, 4) AS bigint),
                    r5 = CAST(SUBSTRING(x.hb, 17, 4) AS bigint),
                    r6 = CAST(SUBSTRING(x.hb, 21, 4) AS bigint),
                    r7 = CAST(SUBSTRING(x.hb, 25, 4) AS bigint)) AS h
-- data zamówienia: sklep rośnie, więc późniejszych zamówień jest więcej
CROSS APPLY (SELECT u = (h.r3 % 1000000) / 1000000.0) AS u
CROSS APPLY (SELECT data_zamowienia = DATEADD(minute,
                CAST(1006560 * CASE WHEN h.r7 % 100 < 60 THEN u.u ELSE SQRT(u.u) END AS int),
                CAST('2025-01-01' AS datetime2(0)))) AS d
-- klient: tylko spośród zarejestrowanych przed datą zamówienia; 15% to B2B
CROSS APPLY (SELECT max_klient = CASE
                WHEN DATEDIFF(day, '2024-01-01', d.data_zamowienia) * 19000 / 1030 > 19000
                THEN 19000
                ELSE DATEDIFF(day, '2024-01-01', d.data_zamowienia) * 19000 / 1030 END) AS m
JOIN sprzedaz.klienci AS k
  ON k.klient_id = CASE WHEN h.r1 % 100 < 15 THEN 1 + h.r2 % 500
                        ELSE 1 + h.r2 % m.max_klient END;

-- ---------------------------------------------------------------------
-- 4. Pozycje zamówień (1–4 na zamówienie, ok. 500 000)
--    Klucz klastrowy (zamowienie_id, nr_pozycji) – pozycje jednego
--    zamówienia leżą obok siebie.
-- ---------------------------------------------------------------------
CREATE TABLE sprzedaz.pozycje_zamowien (
    zamowienie_id  int           NOT NULL,
    nr_pozycji     tinyint       NOT NULL,
    produkt_id     int           NOT NULL
        CONSTRAINT FK_pozycje_produkty REFERENCES sprzedaz.produkty,
    ilosc          smallint      NOT NULL,
    cena           decimal(10,2) NOT NULL,
    CONSTRAINT PK_pozycje_zamowien PRIMARY KEY CLUSTERED (zamowienie_id, nr_pozycji)
);

INSERT INTO sprzedaz.pozycje_zamowien (zamowienie_id, nr_pozycji, produkt_id, ilosc, cena)
SELECT z.zamowienie_id,
       p.value,
       pr.produkt_id,
       CASE WHEN h.r2 % 100 < 80 THEN 1 ELSE 2 + h.r2 % 3 END,
       CASE WHEN h.r3 % 10 = 0 THEN CAST(pr.cena_katalogowa * 0.9 AS decimal(10,2))
            ELSE pr.cena_katalogowa END
FROM sprzedaz.zamowienia AS z
CROSS APPLY GENERATE_SERIES(1, CAST(1 + CAST(SUBSTRING(HASHBYTES('SHA2_256',
                   CONCAT('N', z.zamowienie_id)), 1, 4) AS bigint) % 4 AS int)) AS p
CROSS APPLY (SELECT hb = HASHBYTES('SHA2_256', CONCAT('I', z.zamowienie_id, '-', p.value))) AS x
CROSS APPLY (SELECT r1 = CAST(SUBSTRING(x.hb, 1, 4) AS bigint),
                    r2 = CAST(SUBSTRING(x.hb, 5, 4) AS bigint),
                    r3 = CAST(SUBSTRING(x.hb, 9, 4) AS bigint)) AS h
JOIN sprzedaz.produkty AS pr
  ON pr.produkt_id = CASE WHEN h.r1 % 100 < 30 THEN 1 + h.r1 % 40
                          ELSE 1 + h.r1 % 380 END;

-- Wartość zamówienia = suma pozycji (kolumna zdenormalizowana, jak w wielu sklepach)
UPDATE z
SET    wartosc = s.suma
FROM   sprzedaz.zamowienia AS z
JOIN  (SELECT zamowienie_id, SUM(ilosc * cena) AS suma
       FROM sprzedaz.pozycje_zamowien
       GROUP BY zamowienie_id) AS s
  ON s.zamowienie_id = z.zamowienie_id;
GO

-- ---------------------------------------------------------------------
-- 5. Kontrola
-- ---------------------------------------------------------------------
SELECT 'kategorie' AS tabela, COUNT(*) AS wierszy FROM sprzedaz.kategorie
UNION ALL SELECT 'produkty', COUNT(*) FROM sprzedaz.produkty
UNION ALL SELECT 'klienci', COUNT(*) FROM sprzedaz.klienci
UNION ALL SELECT 'zamowienia', COUNT(*) FROM sprzedaz.zamowienia
UNION ALL SELECT 'pozycje_zamowien', COUNT(*) FROM sprzedaz.pozycje_zamowien;
GO
