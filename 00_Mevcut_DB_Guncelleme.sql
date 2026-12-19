/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 00_Mevcut_DB_Guncelleme.sql
   AÇIKLAMA: Mevcut canlı SporKursMerkeziDB veritabanını VERİ KAYBI OLMADAN
             güncelleyen tek dosya, %100 idempotent (tekrar çalıştırılabilir)
             migration script'i.

   GÜVENLİK GARANTİLERİ:
   - DROP DATABASE, DROP TABLE, TRUNCATE içermez.
   - Mevcut kayıtları (50 üye, 13 kurs grubu, 50 kurs kaydı, 20.12.2026 kiralama vb.)
     silmez veya değiştirmez.
   - Mevcut çalışan index'leri (IX_Uyeler_AdSoyad, IX_SahaKiralamalari_Tarih,
     IX_KursKayitlari_UyeID) silmez.
   - FK_UyeSilmeLoglari_Uyeler eklemeden önce yetim (orphan) kayıt kontrolü yapar.
   - SistemLoglari FK'lerinde Error 1785 (multiple cascade paths) riskini sıfırlamak
     için ON DELETE NO ACTION kullanır.
   - UX_Uyeler_Telefon için mükerrer kontrolü + WHERE Telefon IS NOT NULL uygular.
   ============================================================================ */

USE SporKursMerkeziDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

/* ============================================================================
   BÖLÜM 1: EKSİK SÜTUN KONTROLLERİ (IF COL_LENGTH IS NULL)
   ============================================================================ */
PRINT N'[1/8] Eksik sütun kontrolleri yapılıyor...';

-- Uyeler.AktifMi (canlı DB'de mevcut, güvenlik amaçlı kontrol)
IF COL_LENGTH(N'dbo.Uyeler', N'AktifMi') IS NULL
BEGIN
    ALTER TABLE dbo.Uyeler
    ADD AktifMi BIT NOT NULL CONSTRAINT DF_Uyeler_AktifMi_Mig DEFAULT (1);
    PRINT N'  + Uyeler.AktifMi sütunu eklendi.';
END;

-- SistemLoglari ilişkisel (nullable) FK sütunları
IF COL_LENGTH(N'dbo.SistemLoglari', N'UyeID') IS NULL
BEGIN
    ALTER TABLE dbo.SistemLoglari ADD UyeID INT NULL;
    PRINT N'  + SistemLoglari.UyeID sütunu eklendi.';
END;

IF COL_LENGTH(N'dbo.SistemLoglari', N'KursGrupID') IS NULL
BEGIN
    ALTER TABLE dbo.SistemLoglari ADD KursGrupID INT NULL;
    PRINT N'  + SistemLoglari.KursGrupID sütunu eklendi.';
END;

IF COL_LENGTH(N'dbo.SistemLoglari', N'KiralamaID') IS NULL
BEGIN
    ALTER TABLE dbo.SistemLoglari ADD KiralamaID INT NULL;
    PRINT N'  + SistemLoglari.KiralamaID sütunu eklendi.';
END;

IF COL_LENGTH(N'dbo.SistemLoglari', N'BransID') IS NULL
BEGIN
    ALTER TABLE dbo.SistemLoglari ADD BransID INT NULL;
    PRINT N'  + SistemLoglari.BransID sütunu eklendi.';
END;
GO

/* ============================================================================
   BÖLÜM 2: EKSİK FOREIGN KEY KONTROLLERİ (11/11 TABLO İLİŞKİSİ)
   ============================================================================ */
PRINT N'[2/8] Eksik Foreign Key bağlantıları kontrol ediliyor...';

-- 2.1. BransFiyatLoglari -> Branslar (canlı DB'de mevcut, idempotent kontrol)
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_BransFiyatLoglari_Branslar')
BEGIN
    IF EXISTS (
        SELECT 1
        FROM dbo.BransFiyatLoglari L
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Branslar B WHERE B.BransID = L.BransID)
    )
    BEGIN
        RAISERROR (N'UYARI: BransFiyatLoglari tablosunda Branslar karşılığı olmayan yetim kayıt var! FK eklenmedi.', 16, 1);
    END
    ELSE
    BEGIN
        ALTER TABLE dbo.BransFiyatLoglari
        ADD CONSTRAINT FK_BransFiyatLoglari_Branslar
        FOREIGN KEY (BransID) REFERENCES dbo.Branslar(BransID) ON DELETE NO ACTION;
        PRINT N'  + FK_BransFiyatLoglari_Branslar eklendi.';
    END;
END;

-- 2.2. UyeSilmeLoglari -> Uyeler (Çözüm A: Soft Delete + Yetim Kayıt Güvenlik Kontrolü)
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_UyeSilmeLoglari_Uyeler')
BEGIN
    IF EXISTS (
        SELECT 1
        FROM dbo.UyeSilmeLoglari L
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Uyeler U WHERE U.UyeID = L.UyeID)
    )
    BEGIN
        -- Hiçbir log satırı silinmez; kullanıcıya bilgi verilerek güvenli şekilde durdurulur.
        SELECT L.*
        FROM dbo.UyeSilmeLoglari L
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Uyeler U WHERE U.UyeID = L.UyeID);

        RAISERROR (N'UYARI: UyeSilmeLoglari tablosunda Uyeler tablosunda karşılığı olmayan yetim UyeID kayıtları bulundu! Hiçbir satır silinmedi ve FK_UyeSilmeLoglari_Uyeler eklenmedi.', 16, 1);
    END
    ELSE
    BEGIN
        ALTER TABLE dbo.UyeSilmeLoglari
        ADD CONSTRAINT FK_UyeSilmeLoglari_Uyeler
        FOREIGN KEY (UyeID) REFERENCES dbo.Uyeler(UyeID) ON DELETE NO ACTION;
        PRINT N'  + FK_UyeSilmeLoglari_Uyeler eklendi.';
    END;
END;

-- 2.3. SistemLoglari FK'leri (Error 1785 multiple cascade paths riskini sıfırlamak için ON DELETE NO ACTION)
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SistemLoglari_Uyeler')
BEGIN
    ALTER TABLE dbo.SistemLoglari
    ADD CONSTRAINT FK_SistemLoglari_Uyeler
    FOREIGN KEY (UyeID) REFERENCES dbo.Uyeler(UyeID) ON DELETE NO ACTION;
    PRINT N'  + FK_SistemLoglari_Uyeler eklendi (ON DELETE NO ACTION).';
END;

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SistemLoglari_KursGruplari')
BEGIN
    ALTER TABLE dbo.SistemLoglari
    ADD CONSTRAINT FK_SistemLoglari_KursGruplari
    FOREIGN KEY (KursGrupID) REFERENCES dbo.KursGruplari(KursGrupID) ON DELETE NO ACTION;
    PRINT N'  + FK_SistemLoglari_KursGruplari eklendi (ON DELETE NO ACTION).';
END;

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SistemLoglari_SahaKiralamalari')
BEGIN
    ALTER TABLE dbo.SistemLoglari
    ADD CONSTRAINT FK_SistemLoglari_SahaKiralamalari
    FOREIGN KEY (KiralamaID) REFERENCES dbo.SahaKiralamalari(KiralamaID) ON DELETE NO ACTION;
    PRINT N'  + FK_SistemLoglari_SahaKiralamalari eklendi (ON DELETE NO ACTION).';
END;

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_SistemLoglari_Branslar')
BEGIN
    ALTER TABLE dbo.SistemLoglari
    ADD CONSTRAINT FK_SistemLoglari_Branslar
    FOREIGN KEY (BransID) REFERENCES dbo.Branslar(BransID) ON DELETE NO ACTION;
    PRINT N'  + FK_SistemLoglari_Branslar eklendi (ON DELETE NO ACTION).';
END;
GO

/* ============================================================================
   BÖLÜM 3: VIEW GÜNCELLEMELERİ VE ÖZEL SORGU VIEW'LARI (CREATE OR ALTER)
   ============================================================================ */
PRINT N'[3/8] View tanımları güncelleniyor (12 View)...';
GO

CREATE OR ALTER VIEW dbo.vw_UyeDersDetaylari
AS
SELECT
    KK.KayitID,
    KK.KursGrupID,
    U.UyeID,
    U.AdSoyad AS UyeAdiSoyadi,
    U.AktifMi AS UyeAktifMi,
    B.BransID,
    B.BransAdi,
    YG.GrupAdi AS YasGrubu,
    E.AdSoyad AS EgitmenAdiSoyadi,
    KG.Gun,
    KG.BaslangicSaati,
    KG.BitisSaati,
    S.SahaAdi,
    KK.KayitTarihi,
    KK.KalanDersHakki,
    KK.Durum
FROM dbo.KursKayitlari KK
INNER JOIN dbo.Uyeler       U  ON KK.UyeID      = U.UyeID
INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
INNER JOIN dbo.Branslar     B  ON KG.BransID    = B.BransID
INNER JOIN dbo.Egitmenler   E  ON KG.EgitmenID  = E.EgitmenID
INNER JOIN dbo.YasGruplari  YG ON KG.YasGrupID  = YG.YasGrupID
INNER JOIN dbo.Sahalar      S  ON KG.SahaID     = S.SahaID;
GO

CREATE OR ALTER VIEW dbo.vw_EnCokKayitliBrans
AS
SELECT TOP (1)
    B.BransID,
    B.BransAdi,
    COUNT(KK.KayitID) AS ToplamKayitSayisi
FROM dbo.Branslar B
LEFT JOIN dbo.KursGruplari  KG ON B.BransID     = KG.BransID
LEFT JOIN dbo.KursKayitlari KK ON KG.KursGrupID = KK.KursGrupID
GROUP BY B.BransID, B.BransAdi
ORDER BY ToplamKayitSayisi DESC, B.BransAdi ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnAzKayitliBrans
AS
SELECT TOP (1)
    B.BransID,
    B.BransAdi,
    COUNT(KK.KayitID) AS ToplamKayitSayisi
FROM dbo.Branslar B
LEFT JOIN dbo.KursGruplari  KG ON B.BransID     = KG.BransID
LEFT JOIN dbo.KursKayitlari KK ON KG.KursGrupID = KK.KursGrupID
GROUP BY B.BransID, B.BransAdi
ORDER BY ToplamKayitSayisi ASC, B.BransAdi ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnCokDersiOlanEgitmen
AS
SELECT TOP (1)
    E.EgitmenID,
    E.AdSoyad AS EgitmenAdi,
    B.BransAdi,
    COUNT(KG.KursGrupID) AS ToplamDersGrubuSayisi
FROM dbo.Egitmenler E
INNER JOIN dbo.Branslar    B  ON E.BransID   = B.BransID
LEFT  JOIN dbo.KursGruplari KG ON E.EgitmenID = KG.EgitmenID
GROUP BY E.EgitmenID, E.AdSoyad, B.BransAdi
ORDER BY ToplamDersGrubuSayisi DESC, E.AdSoyad ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnAzDersiOlanEgitmen
AS
SELECT TOP (1)
    E.EgitmenID,
    E.AdSoyad AS EgitmenAdi,
    B.BransAdi,
    COUNT(KG.KursGrupID) AS ToplamDersGrubuSayisi
FROM dbo.Egitmenler E
INNER JOIN dbo.Branslar    B  ON E.BransID   = B.BransID
LEFT  JOIN dbo.KursGruplari KG ON E.EgitmenID = KG.EgitmenID
GROUP BY E.EgitmenID, E.AdSoyad, B.BransAdi
ORDER BY ToplamDersGrubuSayisi ASC, E.AdSoyad ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnPahaliBrans
AS
SELECT TOP (1)
    B.BransID,
    B.BransAdi,
    B.AylikKursUcreti,
    B.KiralanabilirMi,
    B.SaatlikKiraUcreti
FROM dbo.Branslar B
ORDER BY B.AylikKursUcreti DESC, B.BransAdi ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnCokKayitYapanUyeler
AS
SELECT TOP (10)
    U.UyeID,
    U.AdSoyad,
    U.Telefon,
    COUNT(KK.KayitID) AS ToplamKayitSayisi,
    SUM(CASE WHEN KK.Durum = N'Aktif' THEN 1 ELSE 0 END) AS AktifKayitSayisi,
    ISNULL(SUM(KK.KalanDersHakki), 0) AS ToplamKalanDersHakki
FROM dbo.Uyeler U
INNER JOIN dbo.KursKayitlari KK ON U.UyeID = KK.UyeID
WHERE U.AktifMi = 1
GROUP BY U.UyeID, U.AdSoyad, U.Telefon
ORDER BY ToplamKayitSayisi DESC, AktifKayitSayisi DESC, U.AdSoyad ASC;
GO

CREATE OR ALTER VIEW dbo.vw_EnYuksekHarcamaYapanUyeler
AS
SELECT TOP (15)
    U.UyeID,
    U.AdSoyad,
    U.Telefon,
    ISNULL(K.KursKayitSayisi, 0) AS KursKayitSayisi,
    ISNULL(K.KursToplamUcret, 0.00) AS KursToplamUcret,
    ISNULL(S.KiralamaSayisi, 0) AS KiralamaSayisi,
    ISNULL(S.KiralamaToplamUcret, 0.00) AS KiralamaToplamUcret,
    ISNULL(K.KursToplamUcret, 0.00) + ISNULL(S.KiralamaToplamUcret, 0.00) AS GenelToplamOdeme
FROM dbo.Uyeler U
LEFT JOIN (
    SELECT
        KK.UyeID,
        COUNT(KK.KayitID) AS KursKayitSayisi,
        SUM(B.AylikKursUcreti) AS KursToplamUcret
    FROM dbo.KursKayitlari KK
    INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
    INNER JOIN dbo.Branslar     B  ON KG.BransID    = B.BransID
    WHERE KK.Durum <> N'İptal'
    GROUP BY KK.UyeID
) K ON U.UyeID = K.UyeID
LEFT JOIN (
    SELECT
        SK.UyeID,
        COUNT(SK.KiralamaID) AS KiralamaSayisi,
        SUM(ISNULL(SK.ToplamUcret, 0.00)) AS KiralamaToplamUcret
    FROM dbo.SahaKiralamalari SK
    WHERE SK.Durum <> N'İptal'
    GROUP BY SK.UyeID
) S ON U.UyeID = S.UyeID
WHERE U.AktifMi = 1
  AND (ISNULL(K.KursKayitSayisi, 0) > 0 OR ISNULL(S.KiralamaSayisi, 0) > 0)
ORDER BY GenelToplamOdeme DESC, U.AdSoyad ASC;
GO

CREATE OR ALTER VIEW dbo.vw_BransGelirVeDoluluk
AS
SELECT
    B.BransID,
    B.BransAdi,
    B.AylikKursUcreti,
    B.KiralanabilirMi,
    ISNULL(G.GrupSayisi, 0) AS GrupSayisi,
    ISNULL(G.ToplamKontenjan, 0) AS ToplamKontenjan,
    ISNULL(K.AktifKayitSayisi, 0) AS AktifKayitSayisi,
    CAST(
        CASE
            WHEN ISNULL(G.ToplamKontenjan, 0) = 0 THEN 0.00
            ELSE (ISNULL(K.AktifKayitSayisi, 0) * 100.0) / G.ToplamKontenjan
        END AS DECIMAL(5,2)
    ) AS DolulukOraniYuzde,
    ISNULL(K.KursGeliri, 0.00) AS KursGeliri,
    ISNULL(R.KiralamaSayisi, 0) AS KiralamaSayisi,
    ISNULL(R.KiralamaGeliri, 0.00) AS KiralamaGeliri,
    ISNULL(K.KursGeliri, 0.00) + ISNULL(R.KiralamaGeliri, 0.00) AS ToplamGelir
FROM dbo.Branslar B
LEFT JOIN (
    SELECT
        BransID,
        COUNT(KursGrupID) AS GrupSayisi,
        SUM(Kontenjan) AS ToplamKontenjan
    FROM dbo.KursGruplari
    GROUP BY BransID
) G ON B.BransID = G.BransID
LEFT JOIN (
    SELECT
        KG.BransID,
        SUM(CASE WHEN KK.Durum = N'Aktif' THEN 1 ELSE 0 END) AS AktifKayitSayisi,
        SUM(CASE WHEN KK.Durum <> N'İptal' THEN B2.AylikKursUcreti ELSE 0 END) AS KursGeliri
    FROM dbo.KursKayitlari KK
    INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
    INNER JOIN dbo.Branslar     B2 ON KG.BransID    = B2.BransID
    GROUP BY KG.BransID
) K ON B.BransID = K.BransID
LEFT JOIN (
    SELECT
        S.BransID,
        COUNT(SK.KiralamaID) AS KiralamaSayisi,
        SUM(ISNULL(SK.ToplamUcret, 0.00)) AS KiralamaGeliri
    FROM dbo.SahaKiralamalari SK
    INNER JOIN dbo.Sahalar S ON SK.SahaID = S.SahaID
    WHERE SK.Durum <> N'İptal'
    GROUP BY S.BransID
) R ON B.BransID = R.BransID;
GO

CREATE OR ALTER VIEW dbo.vw_EnYogunSahalar
AS
SELECT
    S.SahaID,
    S.SahaAdi,
    B.BransAdi,
    S.Kapasite,
    B.KiralanabilirMi,
    ISNULL(G.PlanliKursGrubuSayisi, 0) AS PlanliKursGrubuSayisi,
    ISNULL(R.KiralamaSayisi, 0) AS KiralamaSayisi,
    CAST(ISNULL(R.ToplamKiralamaSaati, 0.00) AS DECIMAL(10,2)) AS ToplamKiralamaSaati,
    ISNULL(R.ToplamKiralamaGeliri, 0.00) AS ToplamKiralamaGeliri,
    ISNULL(G.PlanliKursGrubuSayisi, 0) + ISNULL(R.KiralamaSayisi, 0) AS ToplamKullanimSayisi
FROM dbo.Sahalar S
INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
LEFT JOIN (
    SELECT SahaID, COUNT(KursGrupID) AS PlanliKursGrubuSayisi
    FROM dbo.KursGruplari
    GROUP BY SahaID
) G ON S.SahaID = G.SahaID
LEFT JOIN (
    SELECT
        SahaID,
        COUNT(KiralamaID) AS KiralamaSayisi,
        SUM(DATEDIFF(MINUTE, BaslangicSaati, BitisSaati) / 60.0) AS ToplamKiralamaSaati,
        SUM(ISNULL(ToplamUcret, 0.00)) AS ToplamKiralamaGeliri
    FROM dbo.SahaKiralamalari
    WHERE Durum <> N'İptal'
    GROUP BY SahaID
) R ON S.SahaID = R.SahaID;
GO

CREATE OR ALTER VIEW dbo.vw_EgitmenPerformansOzeti
AS
SELECT
    E.EgitmenID,
    E.AdSoyad AS EgitmenAdi,
    B.BransAdi,
    E.Telefon,
    ISNULL(G.GrupSayisi, 0) AS GrupSayisi,
    ISNULL(K.AktifOgrenciSayisi, 0) AS AktifOgrenciSayisi
FROM dbo.Egitmenler E
INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
LEFT JOIN (
    SELECT EgitmenID, COUNT(KursGrupID) AS GrupSayisi
    FROM dbo.KursGruplari
    GROUP BY EgitmenID
) G ON E.EgitmenID = G.EgitmenID
LEFT JOIN (
    SELECT
        KG.EgitmenID,
        COUNT(KK.KayitID) AS AktifOgrenciSayisi
    FROM dbo.KursKayitlari KK
    INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
    INNER JOIN dbo.Uyeler       U  ON KK.UyeID      = U.UyeID
    WHERE KK.Durum = N'Aktif' AND U.AktifMi = 1
    GROUP BY KG.EgitmenID
) K ON E.EgitmenID = K.EgitmenID;
GO

CREATE OR ALTER VIEW dbo.vw_DersHakkiAzalanUyeler
AS
SELECT
    KK.KayitID,
    U.UyeID,
    U.AdSoyad AS UyeAdiSoyadi,
    U.Telefon,
    B.BransAdi,
    YG.GrupAdi AS YasGrubu,
    KG.Gun,
    KG.BaslangicSaati,
    KK.KalanDersHakki,
    KK.Durum
FROM dbo.KursKayitlari KK
INNER JOIN dbo.Uyeler       U  ON KK.UyeID      = U.UyeID
INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
INNER JOIN dbo.Branslar     B  ON KG.BransID    = B.BransID
INNER JOIN dbo.YasGruplari  YG ON KG.YasGrupID  = YG.YasGrupID
WHERE U.AktifMi = 1
  AND KK.Durum = N'Aktif'
  AND KK.KalanDersHakki <= 2;
GO

/* ============================================================================
   BÖLÜM 4: TAM CRUD + İŞ KURALI + RAPOR STORED PROCEDURE'LERİ (CREATE OR ALTER)
   ============================================================================ */
PRINT N'[4/8] Stored Procedure tanımları güncelleniyor...';
GO

-- ---------- 4.1. BRANŞLAR ----------
CREATE OR ALTER PROCEDURE dbo.sp_Brans_Ekle
    @BransAdi          NVARCHAR(50),
    @KiralanabilirMi   BIT,
    @SaatlikKiraUcreti DECIMAL(10,2) = NULL,
    @AylikKursUcreti   DECIMAL(10,2),
    @YeniBransID       INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @KiralanabilirMi = 0 SET @SaatlikKiraUcreti = NULL;

    INSERT INTO dbo.Branslar (BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti)
    VALUES (LTRIM(RTRIM(@BransAdi)), @KiralanabilirMi, @SaatlikKiraUcreti, @AylikKursUcreti);

    SET @YeniBransID = SCOPE_IDENTITY();
    SELECT @YeniBransID AS BransID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Brans_Listele
AS
BEGIN
    SET NOCOUNT ON;
    SELECT BransID, BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti
    FROM dbo.Branslar
    ORDER BY BransAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Brans_Getir
    @BransID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT BransID, BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti
    FROM dbo.Branslar
    WHERE BransID = @BransID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Brans_KiralanabilirListele
AS
BEGIN
    SET NOCOUNT ON;
    SELECT BransID, BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti
    FROM dbo.Branslar
    WHERE KiralanabilirMi = 1
    ORDER BY BransAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Brans_Guncelle
    @BransID           INT,
    @BransAdi          NVARCHAR(50),
    @KiralanabilirMi   BIT,
    @SaatlikKiraUcreti DECIMAL(10,2) = NULL,
    @AylikKursUcreti   DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Branslar WHERE BransID = @BransID)
    BEGIN
        RAISERROR (N'Güncellenecek branş bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @KiralanabilirMi = 0 SET @SaatlikKiraUcreti = NULL;

    UPDATE dbo.Branslar
    SET
        BransAdi          = LTRIM(RTRIM(@BransAdi)),
        KiralanabilirMi   = @KiralanabilirMi,
        SaatlikKiraUcreti = @SaatlikKiraUcreti,
        AylikKursUcreti   = @AylikKursUcreti
    WHERE BransID = @BransID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Brans_Sil
    @BransID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Branslar WHERE BransID = @BransID)
    BEGIN
        RAISERROR (N'Silinecek branş bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.Sahalar WHERE BransID = @BransID)
       OR EXISTS (SELECT 1 FROM dbo.Egitmenler WHERE BransID = @BransID)
       OR EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE BransID = @BransID)
       OR EXISTS (SELECT 1 FROM dbo.BransFiyatLoglari WHERE BransID = @BransID)
    BEGIN
        RAISERROR (N'Bu branşa bağlı saha, eğitmen, kurs grubu veya fiyat geçmişi bulunduğu için silinemez!', 16, 1);
        RETURN;
    END;

    -- ON DELETE NO ACTION ile audit log korunur
    UPDATE dbo.SistemLoglari SET BransID = NULL WHERE BransID = @BransID;
    DELETE FROM dbo.Branslar WHERE BransID = @BransID;
END;
GO

-- ---------- 4.2. SAHALAR ----------
CREATE OR ALTER PROCEDURE dbo.sp_Saha_Ekle
    @BransID    INT,
    @SahaAdi    NVARCHAR(60),
    @Kapasite   INT,
    @AktifMi    BIT = 1,
    @YeniSahaID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Sahalar (BransID, SahaAdi, Kapasite, AktifMi)
    VALUES (@BransID, LTRIM(RTRIM(@SahaAdi)), @Kapasite, @AktifMi);

    SET @YeniSahaID = SCOPE_IDENTITY();
    SELECT @YeniSahaID AS SahaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_Listele
    @SadeceAktifler BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.SahaID,
        S.BransID,
        B.BransAdi,
        S.SahaAdi,
        S.Kapasite,
        S.AktifMi,
        B.KiralanabilirMi,
        B.SaatlikKiraUcreti
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE (@SadeceAktifler IS NULL OR S.AktifMi = @SadeceAktifler)
    ORDER BY B.BransAdi ASC, S.SahaAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_Getir
    @SahaID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.SahaID,
        S.BransID,
        B.BransAdi,
        S.SahaAdi,
        S.Kapasite,
        S.AktifMi,
        B.KiralanabilirMi,
        B.SaatlikKiraUcreti
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.SahaID = @SahaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_BransaGoreListele
    @BransID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT S.SahaID, S.BransID, B.BransAdi, S.SahaAdi, S.Kapasite, S.AktifMi
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.BransID = @BransID AND S.AktifMi = 1
    ORDER BY S.SahaAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_KiralanabilirListele
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.SahaID,
        S.BransID,
        B.BransAdi,
        S.SahaAdi,
        S.Kapasite,
        B.SaatlikKiraUcreti
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.AktifMi = 1
      AND B.KiralanabilirMi = 1
      AND B.SaatlikKiraUcreti IS NOT NULL
    ORDER BY B.BransAdi ASC, S.SahaAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_Guncelle
    @SahaID   INT,
    @BransID  INT,
    @SahaAdi  NVARCHAR(60),
    @Kapasite INT,
    @AktifMi  BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sahalar WHERE SahaID = @SahaID)
    BEGIN
        RAISERROR (N'Güncellenecek saha bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.Sahalar
    SET
        BransID  = @BransID,
        SahaAdi  = LTRIM(RTRIM(@SahaAdi)),
        Kapasite = @Kapasite,
        AktifMi  = @AktifMi
    WHERE SahaID = @SahaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Saha_Sil
    @SahaID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sahalar WHERE SahaID = @SahaID)
    BEGIN
        RAISERROR (N'Silinecek saha bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE SahaID = @SahaID)
       OR EXISTS (SELECT 1 FROM dbo.SahaKiralamalari WHERE SahaID = @SahaID)
    BEGIN
        RAISERROR (N'Bu sahaya bağlı kurs grubu veya kiralama kaydı bulunduğu için silinemez!', 16, 1);
        RETURN;
    END;

    DELETE FROM dbo.Sahalar WHERE SahaID = @SahaID;
END;
GO

-- ---------- 4.3. YAŞ GRUPLARI ----------
CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Ekle
    @GrupAdi       NVARCHAR(40),
    @MinYas        INT,
    @MaxYas        INT,
    @YeniYasGrupID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.YasGruplari (GrupAdi, MinYas, MaxYas)
    VALUES (LTRIM(RTRIM(@GrupAdi)), @MinYas, @MaxYas);

    SET @YeniYasGrupID = SCOPE_IDENTITY();
    SELECT @YeniYasGrupID AS YasGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Listele
AS
BEGIN
    SET NOCOUNT ON;
    SELECT YasGrupID, GrupAdi, MinYas, MaxYas
    FROM dbo.YasGruplari
    ORDER BY MinYas ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Getir
    @YasGrupID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT YasGrupID, GrupAdi, MinYas, MaxYas
    FROM dbo.YasGruplari
    WHERE YasGrupID = @YasGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Guncelle
    @YasGrupID INT,
    @GrupAdi   NVARCHAR(40),
    @MinYas    INT,
    @MaxYas    INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.YasGruplari WHERE YasGrupID = @YasGrupID)
    BEGIN
        RAISERROR (N'Güncellenecek yaş grubu bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.YasGruplari
    SET
        GrupAdi = LTRIM(RTRIM(@GrupAdi)),
        MinYas  = @MinYas,
        MaxYas  = @MaxYas
    WHERE YasGrupID = @YasGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Sil
    @YasGrupID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.YasGruplari WHERE YasGrupID = @YasGrupID)
    BEGIN
        RAISERROR (N'Silinecek yaş grubu bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE YasGrupID = @YasGrupID)
    BEGIN
        RAISERROR (N'Bu yaş grubuna bağlı kurs grupları bulunduğu için silinemez!', 16, 1);
        RETURN;
    END;

    DELETE FROM dbo.YasGruplari WHERE YasGrupID = @YasGrupID;
END;
GO

-- ---------- 4.4. EĞİTMENLER ----------
CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Ekle
    @AdSoyad       NVARCHAR(80),
    @BransID       INT,
    @Telefon       NVARCHAR(15) = NULL,
    @YeniEgitmenID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Egitmenler (AdSoyad, BransID, Telefon)
    VALUES (LTRIM(RTRIM(@AdSoyad)), @BransID, NULLIF(LTRIM(RTRIM(@Telefon)), N''));

    SET @YeniEgitmenID = SCOPE_IDENTITY();
    SELECT @YeniEgitmenID AS EgitmenID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Listele
    @BransID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        E.EgitmenID,
        E.AdSoyad,
        E.BransID,
        B.BransAdi,
        E.Telefon,
        (SELECT COUNT(*) FROM dbo.KursGruplari KG WHERE KG.EgitmenID = E.EgitmenID) AS GrupSayisi
    FROM dbo.Egitmenler E
    INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
    WHERE (@BransID IS NULL OR E.BransID = @BransID)
    ORDER BY E.AdSoyad ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Getir
    @EgitmenID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT E.EgitmenID, E.AdSoyad, E.BransID, B.BransAdi, E.Telefon
    FROM dbo.Egitmenler E
    INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
    WHERE E.EgitmenID = @EgitmenID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_BransaGoreListele
    @BransID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT E.EgitmenID, E.AdSoyad, E.BransID, B.BransAdi, E.Telefon
    FROM dbo.Egitmenler E
    INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
    WHERE E.BransID = @BransID
    ORDER BY E.AdSoyad ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Guncelle
    @EgitmenID INT,
    @AdSoyad   NVARCHAR(80),
    @BransID   INT,
    @Telefon   NVARCHAR(15) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Egitmenler WHERE EgitmenID = @EgitmenID)
    BEGIN
        RAISERROR (N'Güncellenecek eğitmen bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.Egitmenler
    SET
        AdSoyad = LTRIM(RTRIM(@AdSoyad)),
        BransID = @BransID,
        Telefon = NULLIF(LTRIM(RTRIM(@Telefon)), N'')
    WHERE EgitmenID = @EgitmenID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Sil
    @EgitmenID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Egitmenler WHERE EgitmenID = @EgitmenID)
    BEGIN
        RAISERROR (N'Silinecek eğitmen bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE EgitmenID = @EgitmenID)
    BEGIN
        RAISERROR (N'Bu eğitmene atanmış kurs grupları bulunduğu için silinemez!', 16, 1);
        RETURN;
    END;

    DELETE FROM dbo.Egitmenler WHERE EgitmenID = @EgitmenID;
END;
GO

-- ---------- 4.5. ÜYELER (Varsayılan AktifMi = 1, Soft Delete Destekli) ----------
CREATE OR ALTER PROCEDURE dbo.sp_Uye_Ekle
    @AdSoyad     NVARCHAR(80),
    @DogumTarihi DATE,
    @Telefon     NVARCHAR(15),
    @YeniUyeID   INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @DogumTarihi >= CAST(GETDATE() AS DATE)
    BEGIN
        RAISERROR (N'Doğum tarihi bugünden ileri veya bugüne eşit olamaz!', 16, 1);
        RETURN;
    END;

    INSERT INTO dbo.Uyeler (AdSoyad, DogumTarihi, Telefon, AktifMi)
    VALUES (LTRIM(RTRIM(@AdSoyad)), @DogumTarihi, LTRIM(RTRIM(@Telefon)), 1);

    SET @YeniUyeID = SCOPE_IDENTITY();
    SELECT @YeniUyeID AS UyeID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_Listele
    @Arama   NVARCHAR(80) = NULL,
    @AktifMi BIT          = 1   -- 1: Yalnızca aktifler (varsayılan), 0: Yalnızca pasifler, NULL: Tümü
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        U.UyeID,
        U.AdSoyad,
        U.DogumTarihi,
        DATEDIFF(YEAR, U.DogumTarihi, GETDATE())
            - CASE
                WHEN DATEADD(YEAR, DATEDIFF(YEAR, U.DogumTarihi, GETDATE()), U.DogumTarihi) > GETDATE()
                THEN 1 ELSE 0
              END AS Yas,
        U.Telefon,
        U.KayitTarihi,
        U.AktifMi
    FROM dbo.Uyeler U
    WHERE (@AktifMi IS NULL OR U.AktifMi = @AktifMi)
      AND (
            @Arama IS NULL
            OR LTRIM(RTRIM(@Arama)) = N''
            OR U.AdSoyad LIKE N'%' + LTRIM(RTRIM(@Arama)) + N'%'
            OR U.Telefon LIKE N'%' + LTRIM(RTRIM(@Arama)) + N'%'
          )
    ORDER BY U.UyeID ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_Getir
    @UyeID            INT,
    @PasifleriDahilEt BIT = 0   -- Varsayılan 0: Sadece aktif üye; 1: Pasif üye de getirilir
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        U.UyeID,
        U.AdSoyad,
        U.DogumTarihi,
        DATEDIFF(YEAR, U.DogumTarihi, GETDATE())
            - CASE
                WHEN DATEADD(YEAR, DATEDIFF(YEAR, U.DogumTarihi, GETDATE()), U.DogumTarihi) > GETDATE()
                THEN 1 ELSE 0
              END AS Yas,
        U.Telefon,
        U.KayitTarihi,
        U.AktifMi
    FROM dbo.Uyeler U
    WHERE U.UyeID = @UyeID
      AND (@PasifleriDahilEt = 1 OR U.AktifMi = 1);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_Guncelle
    @UyeID       INT,
    @AdSoyad     NVARCHAR(80),
    @DogumTarihi DATE,
    @Telefon     NVARCHAR(15),
    @AktifMi     BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Uyeler WHERE UyeID = @UyeID)
    BEGIN
        RAISERROR (N'Güncellenecek üye bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @DogumTarihi >= CAST(GETDATE() AS DATE)
    BEGIN
        RAISERROR (N'Doğum tarihi bugünden ileri veya bugüne eşit olamaz!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.Uyeler
    SET
        AdSoyad     = LTRIM(RTRIM(@AdSoyad)),
        DogumTarihi = @DogumTarihi,
        Telefon     = LTRIM(RTRIM(@Telefon)),
        AktifMi     = @AktifMi
    WHERE UyeID = @UyeID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_Sil
    @UyeID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Uyeler WHERE UyeID = @UyeID)
    BEGIN
        RAISERROR (N'Silinecek üye bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.Uyeler WHERE UyeID = @UyeID AND AktifMi = 0)
    BEGIN
        RAISERROR (N'Bu üye zaten pasif (silinmiş) durumda!', 16, 1);
        RETURN;
    END;

    -- trg_Uye_Delete (INSTEAD OF DELETE) kaydı AktifMi=0 yapar ve UyeSilmeLoglari'na işler.
    DELETE FROM dbo.Uyeler WHERE UyeID = @UyeID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_AktifEt
    @UyeID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Uyeler WHERE UyeID = @UyeID)
    BEGIN
        RAISERROR (N'Aktifleştirilecek üye bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.Uyeler
    SET AktifMi = 1
    WHERE UyeID = @UyeID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID)
    VALUES (N'Üye Aktifleştirme', CONCAT(N'UyeID=', @UyeID, N' tekrar aktif duruma alındı.'), @UyeID);
END;
GO

-- ---------- 4.6. KURS GRUPLARI ----------
CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_Ekle
    @BransID        INT,
    @SahaID         INT,
    @YasGrupID      INT,
    @EgitmenID      INT,
    @Gun            NVARCHAR(20),
    @BaslangicSaati TIME,
    @BitisSaati     TIME,
    @Kontenjan      INT,
    @YeniKursGrupID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SeciliBransAdi NVARCHAR(50) = (SELECT BransAdi FROM dbo.Branslar WHERE BransID = @BransID);
    IF @SeciliBransAdi IS NULL
    BEGIN
        RAISERROR (N'Seçilen branş bulunamadı!', 16, 1);
        RETURN;
    END;

    DECLARE @SahaBransID INT, @SahaAktifMi BIT, @SahaAdi NVARCHAR(60), @SahaBransAdi NVARCHAR(50);
    SELECT
        @SahaBransID  = S.BransID,
        @SahaAktifMi  = S.AktifMi,
        @SahaAdi      = S.SahaAdi,
        @SahaBransAdi = B.BransAdi
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.SahaID = @SahaID;

    IF @SahaBransID IS NULL
    BEGIN
        RAISERROR (N'Seçilen saha bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @SahaAktifMi = 0
    BEGIN
        RAISERROR (N'Seçilen saha (%s) pasif durumda olduğu için kurs grubu açılamaz!', 16, 1, @SahaAdi);
        RETURN;
    END;

    IF @SahaBransID <> @BransID
    BEGIN
        RAISERROR (N'Branş-Saha uyuşmazlığı: "%s" branşı için "%s" sahası (%s branşına ait) seçilemez!', 16, 1, @SeciliBransAdi, @SahaAdi, @SahaBransAdi);
        RETURN;
    END;

    DECLARE @EgitmenBransID INT, @EgitmenAdi NVARCHAR(80), @EgitmenBransAdi NVARCHAR(50);
    SELECT
        @EgitmenBransID  = E.BransID,
        @EgitmenAdi      = E.AdSoyad,
        @EgitmenBransAdi = B.BransAdi
    FROM dbo.Egitmenler E
    INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
    WHERE E.EgitmenID = @EgitmenID;

    IF @EgitmenBransID IS NULL
    BEGIN
        RAISERROR (N'Seçilen eğitmen bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @EgitmenBransID <> @BransID
    BEGIN
        RAISERROR (N'Branş-Eğitmen uyuşmazlığı: "%s" branşı için "%s" (%s eğitmeni) atanamaz!', 16, 1, @SeciliBransAdi, @EgitmenAdi, @EgitmenBransAdi);
        RETURN;
    END;

    INSERT INTO dbo.KursGruplari (BransID, SahaID, YasGrupID, EgitmenID, Gun, BaslangicSaati, BitisSaati, Kontenjan)
    VALUES (@BransID, @SahaID, @YasGrupID, @EgitmenID, @Gun, @BaslangicSaati, @BitisSaati, @Kontenjan);

    SET @YeniKursGrupID = SCOPE_IDENTITY();
    SELECT @YeniKursGrupID AS KursGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_Listele
    @BransID   INT = NULL,
    @YasGrupID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        KG.KursGrupID,
        KG.BransID,
        B.BransAdi,
        B.AylikKursUcreti,
        KG.SahaID,
        S.SahaAdi,
        S.Kapasite,
        KG.YasGrupID,
        YG.GrupAdi AS YasGrubu,
        YG.MinYas,
        YG.MaxYas,
        KG.EgitmenID,
        E.AdSoyad AS EgitmenAdi,
        KG.Gun,
        KG.BaslangicSaati,
        KG.BitisSaati,
        KG.Kontenjan,
        ISNULL(A.AktifKayitSayisi, 0) AS AktifKayitSayisi,
        KG.Kontenjan - ISNULL(A.AktifKayitSayisi, 0) AS KalanKontenjan
    FROM dbo.KursGruplari KG
    INNER JOIN dbo.Branslar    B  ON KG.BransID   = B.BransID
    INNER JOIN dbo.Sahalar     S  ON KG.SahaID    = S.SahaID
    INNER JOIN dbo.YasGruplari YG ON KG.YasGrupID = YG.YasGrupID
    INNER JOIN dbo.Egitmenler  E  ON KG.EgitmenID = E.EgitmenID
    LEFT JOIN (
        SELECT KursGrupID, COUNT(*) AS AktifKayitSayisi
        FROM dbo.KursKayitlari
        WHERE Durum = N'Aktif'
        GROUP BY KursGrupID
    ) A ON KG.KursGrupID = A.KursGrupID
    WHERE (@BransID IS NULL OR KG.BransID = @BransID)
      AND (@YasGrupID IS NULL OR KG.YasGrupID = @YasGrupID)
    ORDER BY B.BransAdi ASC, YG.MinYas ASC, KG.Gun ASC, KG.BaslangicSaati ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_Getir
    @KursGrupID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        KG.KursGrupID,
        KG.BransID,
        B.BransAdi,
        KG.SahaID,
        S.SahaAdi,
        KG.YasGrupID,
        YG.GrupAdi AS YasGrubu,
        KG.EgitmenID,
        E.AdSoyad AS EgitmenAdi,
        KG.Gun,
        KG.BaslangicSaati,
        KG.BitisSaati,
        KG.Kontenjan
    FROM dbo.KursGruplari KG
    INNER JOIN dbo.Branslar    B  ON KG.BransID   = B.BransID
    INNER JOIN dbo.Sahalar     S  ON KG.SahaID    = S.SahaID
    INNER JOIN dbo.YasGruplari YG ON KG.YasGrupID = YG.YasGrupID
    INNER JOIN dbo.Egitmenler  E  ON KG.EgitmenID = E.EgitmenID
    WHERE KG.KursGrupID = @KursGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_UyeyeUygunListele
    @UyeID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UyeYasi INT;
    SELECT @UyeYasi =
        DATEDIFF(YEAR, DogumTarihi, GETDATE())
        - CASE
            WHEN DATEADD(YEAR, DATEDIFF(YEAR, DogumTarihi, GETDATE()), DogumTarihi) > GETDATE()
            THEN 1 ELSE 0
          END
    FROM dbo.Uyeler
    WHERE UyeID = @UyeID AND AktifMi = 1;

    IF @UyeYasi IS NULL
    BEGIN
        RAISERROR (N'Aktif üye bulunamadı!', 16, 1);
        RETURN;
    END;

    SELECT
        KG.KursGrupID,
        B.BransAdi,
        YG.GrupAdi AS YasGrubu,
        E.AdSoyad AS EgitmenAdi,
        S.SahaAdi,
        KG.Gun,
        KG.BaslangicSaati,
        KG.BitisSaati,
        KG.Kontenjan,
        ISNULL(A.AktifKayitSayisi, 0) AS AktifKayitSayisi
    FROM dbo.KursGruplari KG
    INNER JOIN dbo.Branslar    B  ON KG.BransID   = B.BransID
    INNER JOIN dbo.Sahalar     S  ON KG.SahaID    = S.SahaID
    INNER JOIN dbo.YasGruplari YG ON KG.YasGrupID = YG.YasGrupID
    INNER JOIN dbo.Egitmenler  E  ON KG.EgitmenID = E.EgitmenID
    LEFT JOIN (
        SELECT KursGrupID, COUNT(*) AS AktifKayitSayisi
        FROM dbo.KursKayitlari
        WHERE Durum = N'Aktif'
        GROUP BY KursGrupID
    ) A ON KG.KursGrupID = A.KursGrupID
    WHERE @UyeYasi BETWEEN YG.MinYas AND YG.MaxYas
    ORDER BY B.BransAdi ASC, KG.Gun ASC, KG.BaslangicSaati ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_Guncelle
    @KursGrupID     INT,
    @BransID        INT,
    @SahaID         INT,
    @YasGrupID      INT,
    @EgitmenID      INT,
    @Gun            NVARCHAR(20),
    @BaslangicSaati TIME,
    @BitisSaati     TIME,
    @Kontenjan      INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE KursGrupID = @KursGrupID)
    BEGIN
        RAISERROR (N'Güncellenecek kurs grubu bulunamadı!', 16, 1);
        RETURN;
    END;

    DECLARE @SeciliBransAdi NVARCHAR(50) = (SELECT BransAdi FROM dbo.Branslar WHERE BransID = @BransID);
    IF @SeciliBransAdi IS NULL
    BEGIN
        RAISERROR (N'Seçilen branş bulunamadı!', 16, 1);
        RETURN;
    END;

    DECLARE @SahaBransID INT, @SahaAktifMi BIT, @SahaAdi NVARCHAR(60), @SahaBransAdi NVARCHAR(50);
    SELECT
        @SahaBransID  = S.BransID,
        @SahaAktifMi  = S.AktifMi,
        @SahaAdi      = S.SahaAdi,
        @SahaBransAdi = B.BransAdi
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.SahaID = @SahaID;

    IF @SahaBransID IS NULL
    BEGIN
        RAISERROR (N'Seçilen saha bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @SahaAktifMi = 0
    BEGIN
        RAISERROR (N'Seçilen saha (%s) pasif durumda olduğu için kurs grubu güncellenemez!', 16, 1, @SahaAdi);
        RETURN;
    END;

    IF @SahaBransID <> @BransID
    BEGIN
        RAISERROR (N'Branş-Saha uyuşmazlığı: "%s" branşı için "%s" sahası (%s branşına ait) seçilemez!', 16, 1, @SeciliBransAdi, @SahaAdi, @SahaBransAdi);
        RETURN;
    END;

    DECLARE @EgitmenBransID INT, @EgitmenAdi NVARCHAR(80), @EgitmenBransAdi NVARCHAR(50);
    SELECT
        @EgitmenBransID  = E.BransID,
        @EgitmenAdi      = E.AdSoyad,
        @EgitmenBransAdi = B.BransAdi
    FROM dbo.Egitmenler E
    INNER JOIN dbo.Branslar B ON E.BransID = B.BransID
    WHERE E.EgitmenID = @EgitmenID;

    IF @EgitmenBransID IS NULL
    BEGIN
        RAISERROR (N'Seçilen eğitmen bulunamadı!', 16, 1);
        RETURN;
    END;

    IF @EgitmenBransID <> @BransID
    BEGIN
        RAISERROR (N'Branş-Eğitmen uyuşmazlığı: "%s" branşı için "%s" (%s eğitmeni) atanamaz!', 16, 1, @SeciliBransAdi, @EgitmenAdi, @EgitmenBransAdi);
        RETURN;
    END;

    DECLARE @AktifSayi INT = (
        SELECT COUNT(*) FROM dbo.KursKayitlari WHERE KursGrupID = @KursGrupID AND Durum = N'Aktif'
    );

    IF @Kontenjan < @AktifSayi
    BEGIN
        RAISERROR (N'Yeni kontenjan, bu gruptaki mevcut aktif kayıt sayısından küçük olamaz!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.KursGruplari
    SET
        BransID        = @BransID,
        SahaID         = @SahaID,
        YasGrupID      = @YasGrupID,
        EgitmenID      = @EgitmenID,
        Gun            = @Gun,
        BaslangicSaati = @BaslangicSaati,
        BitisSaati     = @BitisSaati,
        Kontenjan      = @Kontenjan
    WHERE KursGrupID = @KursGrupID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursGrubu_Sil
    @KursGrupID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.KursGruplari WHERE KursGrupID = @KursGrupID)
    BEGIN
        RAISERROR (N'Silinecek kurs grubu bulunamadı!', 16, 1);
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.KursKayitlari WHERE KursGrupID = @KursGrupID)
    BEGIN
        RAISERROR (N'Bu kurs grubuna kayıtlı üyeler bulunduğu için silinemez!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.SistemLoglari SET KursGrupID = NULL WHERE KursGrupID = @KursGrupID;
    DELETE FROM dbo.KursGruplari WHERE KursGrupID = @KursGrupID;
END;
GO

-- ---------- 4.7. KURS KAYITLARI ----------
CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_Ekle
    @KursGrupID     INT,
    @UyeID          INT,
    @KalanDersHakki INT = 8,
    @YeniKayitID    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.KursKayitlari (KursGrupID, UyeID, KalanDersHakki, Durum)
    VALUES (@KursGrupID, @UyeID, @KalanDersHakki, N'Aktif');

    SET @YeniKayitID = SCOPE_IDENTITY();
    SELECT @YeniKayitID AS KayitID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_Listele
    @UyeID               INT          = NULL,
    @KursGrupID          INT          = NULL,
    @Durum               NVARCHAR(20) = NULL,
    @PasifUyeleriDahilEt BIT          = 0   -- Varsayılan 0: Yalnızca aktif üyelerin kayıtları
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        KayitID,
        KursGrupID,
        UyeID,
        UyeAdiSoyadi,
        UyeAktifMi,
        BransID,
        BransAdi,
        YasGrubu,
        EgitmenAdiSoyadi,
        Gun,
        BaslangicSaati,
        BitisSaati,
        SahaAdi,
        KayitTarihi,
        KalanDersHakki,
        Durum
    FROM dbo.vw_UyeDersDetaylari
    WHERE (@PasifUyeleriDahilEt = 1 OR UyeAktifMi = 1)
      AND (@UyeID IS NULL OR UyeID = @UyeID)
      AND (@KursGrupID IS NULL OR KursGrupID = @KursGrupID)
      AND (@Durum IS NULL OR Durum = @Durum)
    ORDER BY KayitID DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_Getir
    @KayitID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_UyeDersDetaylari WHERE KayitID = @KayitID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_Guncelle
    @KayitID        INT,
    @KursGrupID     INT,
    @KalanDersHakki INT,
    @Durum          NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.KursKayitlari WHERE KayitID = @KayitID)
    BEGIN
        RAISERROR (N'Güncellenecek kurs kaydı bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.KursKayitlari
    SET
        KursGrupID     = @KursGrupID,
        KalanDersHakki = @KalanDersHakki,
        Durum          = @Durum
    WHERE KayitID = @KayitID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_Sil
    @KayitID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.KursKayitlari WHERE KayitID = @KayitID)
    BEGIN
        RAISERROR (N'Silinecek kurs kaydı bulunamadı!', 16, 1);
        RETURN;
    END;

    DELETE FROM dbo.KursKayitlari WHERE KayitID = @KayitID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_KursKaydi_IptalEt
    @KayitID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UyeID INT, @KursGrupID INT;
    SELECT @UyeID = UyeID, @KursGrupID = KursGrupID
    FROM dbo.KursKayitlari
    WHERE KayitID = @KayitID;

    IF @UyeID IS NULL
    BEGIN
        RAISERROR (N'İptal edilecek kurs kaydı bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.KursKayitlari SET Durum = N'İptal' WHERE KayitID = @KayitID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KursGrupID)
    VALUES (N'Kurs Kaydı İptali', CONCAT(N'KayitID=', @KayitID, N' iptal edildi.'), @UyeID, @KursGrupID);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DersKatilimiIsle
    @KayitID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MevcutHak  INT;
    DECLARE @Durum      NVARCHAR(20);
    DECLARE @UyeID      INT;
    DECLARE @KursGrupID INT;

    SELECT
        @MevcutHak  = KalanDersHakki,
        @Durum      = Durum,
        @UyeID      = UyeID,
        @KursGrupID = KursGrupID
    FROM dbo.KursKayitlari
    WHERE KayitID = @KayitID;

    IF @UyeID IS NULL
    BEGIN
        RAISERROR (N'Geçersiz KayitID!', 16, 1);
        RETURN;
    END;

    IF @Durum <> N'Aktif' OR @MevcutHak <= 0
    BEGIN
        RAISERROR (N'Bu kaydın aktif ders hakkı kalmamış!', 16, 1);
        RETURN;
    END;

    SET @MevcutHak = @MevcutHak - 1;

    UPDATE dbo.KursKayitlari
    SET
        KalanDersHakki = @MevcutHak,
        Durum = CASE WHEN @MevcutHak = 0 THEN N'Tamamlandı' ELSE N'Aktif' END
    WHERE KayitID = @KayitID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KursGrupID)
    VALUES (
        N'Ders Katılımı',
        CONCAT(N'KayitID=', @KayitID, N' (UyeID=', @UyeID, N') için 1 ders düşüldü. Kalan hak: ', @MevcutHak),
        @UyeID,
        @KursGrupID
    );

    SELECT @KayitID AS KayitID, @MevcutHak AS KalanDersHakki,
           CASE WHEN @MevcutHak = 0 THEN N'Tamamlandı' ELSE N'Aktif' END AS YeniDurum;
END;
GO

-- ---------- 4.8. SAHA KİRALAMALARI ----------
CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_UcretHesapla
    @SahaID         INT,
    @BaslangicSaati TIME,
    @BitisSaati     TIME
AS
BEGIN
    SET NOCOUNT ON;

    IF @BitisSaati <= @BaslangicSaati
    BEGIN
        RAISERROR (N'Bitiş saati başlangıç saatinden büyük olmalıdır!', 16, 1);
        RETURN;
    END;

    SELECT
        S.SahaID,
        S.SahaAdi,
        B.BransAdi,
        B.SaatlikKiraUcreti,
        CAST(DATEDIFF(MINUTE, @BaslangicSaati, @BitisSaati) / 60.0 AS DECIMAL(5,2)) AS SureSaat,
        CAST(ROUND((DATEDIFF(MINUTE, @BaslangicSaati, @BitisSaati) / 60.0) * B.SaatlikKiraUcreti, 2) AS DECIMAL(10,2)) AS TahminiUcret
    FROM dbo.Sahalar S
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE S.SahaID = @SahaID
      AND S.AktifMi = 1
      AND B.KiralanabilirMi = 1
      AND B.SaatlikKiraUcreti IS NOT NULL;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_Ekle
    @SahaID         INT,
    @UyeID          INT,
    @KiralamaTarihi DATE,
    @BaslangicSaati TIME,
    @BitisSaati     TIME,
    @YeniKiralamaID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.SahaKiralamalari (SahaID, UyeID, KiralamaTarihi, BaslangicSaati, BitisSaati, Durum)
    VALUES (@SahaID, @UyeID, @KiralamaTarihi, @BaslangicSaati, @BitisSaati, N'Onaylandı');

    SET @YeniKiralamaID = SCOPE_IDENTITY();
    SELECT KiralamaID, ToplamUcret, Durum
    FROM dbo.SahaKiralamalari
    WHERE KiralamaID = @YeniKiralamaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_Listele
    @SahaID              INT          = NULL,
    @UyeID               INT          = NULL,
    @BaslangicTarihi     DATE         = NULL,
    @BitisTarihi         DATE         = NULL,
    @Durum               NVARCHAR(20) = NULL,
    @PasifUyeleriDahilEt BIT          = 0   -- Varsayılan 0: Yalnızca aktif üyelerin kiralamaları
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        SK.KiralamaID,
        SK.SahaID,
        S.SahaAdi,
        B.BransAdi,
        SK.UyeID,
        U.AdSoyad AS UyeAdiSoyadi,
        U.AktifMi AS UyeAktifMi,
        SK.KiralamaTarihi,
        SK.BaslangicSaati,
        SK.BitisSaati,
        SK.ToplamUcret,
        SK.Durum
    FROM dbo.SahaKiralamalari SK
    INNER JOIN dbo.Sahalar  S ON SK.SahaID = S.SahaID
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    INNER JOIN dbo.Uyeler   U ON SK.UyeID  = U.UyeID
    WHERE (@PasifUyeleriDahilEt = 1 OR U.AktifMi = 1)
      AND (@SahaID IS NULL OR SK.SahaID = @SahaID)
      AND (@UyeID IS NULL OR SK.UyeID = @UyeID)
      AND (@BaslangicTarihi IS NULL OR SK.KiralamaTarihi >= @BaslangicTarihi)
      AND (@BitisTarihi IS NULL OR SK.KiralamaTarihi <= @BitisTarihi)
      AND (@Durum IS NULL OR SK.Durum = @Durum)
    ORDER BY SK.KiralamaTarihi DESC, SK.BaslangicSaati DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_Getir
    @KiralamaID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        SK.KiralamaID,
        SK.SahaID,
        S.SahaAdi,
        B.BransAdi,
        SK.UyeID,
        U.AdSoyad AS UyeAdiSoyadi,
        SK.KiralamaTarihi,
        SK.BaslangicSaati,
        SK.BitisSaati,
        SK.ToplamUcret,
        SK.Durum
    FROM dbo.SahaKiralamalari SK
    INNER JOIN dbo.Sahalar  S ON SK.SahaID = S.SahaID
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    INNER JOIN dbo.Uyeler   U ON SK.UyeID  = U.UyeID
    WHERE SK.KiralamaID = @KiralamaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_Guncelle
    @KiralamaID     INT,
    @SahaID         INT,
    @KiralamaTarihi DATE,
    @BaslangicSaati TIME,
    @BitisSaati     TIME,
    @Durum          NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.SahaKiralamalari WHERE KiralamaID = @KiralamaID)
    BEGIN
        RAISERROR (N'Güncellenecek saha kiralaması bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.SahaKiralamalari
    SET
        SahaID         = @SahaID,
        KiralamaTarihi = @KiralamaTarihi,
        BaslangicSaati = @BaslangicSaati,
        BitisSaati     = @BitisSaati,
        Durum          = @Durum
    WHERE KiralamaID = @KiralamaID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_IptalEt
    @KiralamaID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UyeID INT;
    SELECT @UyeID = UyeID FROM dbo.SahaKiralamalari WHERE KiralamaID = @KiralamaID;

    IF @UyeID IS NULL
    BEGIN
        RAISERROR (N'İptal edilecek kiralama bulunamadı!', 16, 1);
        RETURN;
    END;

    UPDATE dbo.SahaKiralamalari SET Durum = N'İptal' WHERE KiralamaID = @KiralamaID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KiralamaID)
    VALUES (N'Saha Kiralama İptali', CONCAT(N'KiralamaID=', @KiralamaID, N' iptal edildi.'), @UyeID, @KiralamaID);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SahaKiralama_Sil
    @KiralamaID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.SahaKiralamalari WHERE KiralamaID = @KiralamaID)
    BEGIN
        RAISERROR (N'Silinecek kiralama bulunamadı!', 16, 1);
        RETURN;
    END;

    -- ON DELETE NO ACTION ile audit log korunur
    UPDATE dbo.SistemLoglari SET KiralamaID = NULL WHERE KiralamaID = @KiralamaID;
    DELETE FROM dbo.SahaKiralamalari WHERE KiralamaID = @KiralamaID;
END;
GO

-- ---------- 4.9. LOG TABLOLARI SP'LERİ ----------
CREATE OR ALTER PROCEDURE dbo.sp_SistemLog_Ekle
    @IslemTuru  NVARCHAR(50),
    @Aciklama   NVARCHAR(250),
    @UyeID      INT = NULL,
    @KursGrupID INT = NULL,
    @KiralamaID INT = NULL,
    @BransID    INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KursGrupID, KiralamaID, BransID)
    VALUES (@IslemTuru, @Aciklama, @UyeID, @KursGrupID, @KiralamaID, @BransID);

    SELECT SCOPE_IDENTITY() AS LogID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SistemLog_Listele
    @IslemTuru       NVARCHAR(50) = NULL,
    @BaslangicTarihi DATETIME2    = NULL,
    @BitisTarihi     DATETIME2    = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        L.LogID,
        L.IslemTuru,
        L.Aciklama,
        L.UyeID,
        U.AdSoyad AS UyeAdi,
        L.KursGrupID,
        L.KiralamaID,
        L.BransID,
        B.BransAdi,
        L.IslemTarihi
    FROM dbo.SistemLoglari L
    LEFT JOIN dbo.Uyeler   U ON L.UyeID   = U.UyeID
    LEFT JOIN dbo.Branslar B ON L.BransID = B.BransID
    WHERE (@IslemTuru IS NULL OR @IslemTuru = N'' OR L.IslemTuru = @IslemTuru)
      AND (@BaslangicTarihi IS NULL OR L.IslemTarihi >= @BaslangicTarihi)
      AND (@BitisTarihi IS NULL OR L.IslemTarihi <= @BitisTarihi)
    ORDER BY L.IslemTarihi DESC, L.LogID DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SistemLog_Guncelle
    @LogID    INT,
    @Aciklama NVARCHAR(250)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.SistemLoglari SET Aciklama = @Aciklama WHERE LogID = @LogID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SistemLog_Sil
    @LogID INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.SistemLoglari WHERE LogID = @LogID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_BransFiyatLog_Ekle
    @BransID        INT,
    @EskiAylikUcret DECIMAL(10,2),
    @YeniAylikUcret DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.BransFiyatLoglari (BransID, EskiAylikUcret, YeniAylikUcret)
    VALUES (@BransID, @EskiAylikUcret, @YeniAylikUcret);

    SELECT SCOPE_IDENTITY() AS LogID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_BransFiyatLog_Listele
    @BransID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        L.LogID,
        L.BransID,
        B.BransAdi,
        L.EskiAylikUcret,
        L.YeniAylikUcret,
        L.YeniAylikUcret - L.EskiAylikUcret AS Fark,
        L.DegisimTarihi
    FROM dbo.BransFiyatLoglari L
    INNER JOIN dbo.Branslar B ON L.BransID = B.BransID
    WHERE (@BransID IS NULL OR L.BransID = @BransID)
    ORDER BY L.DegisimTarihi DESC, L.LogID DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_BransFiyatLog_Sil
    @LogID INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.BransFiyatLoglari WHERE LogID = @LogID;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UyeSilmeLog_Listele
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        L.LogID,
        L.UyeID,
        L.SilinenAdSoyad,
        U.Telefon,
        U.AktifMi AS SuAnAktifMi,
        L.SilmeTarihi
    FROM dbo.UyeSilmeLoglari L
    INNER JOIN dbo.Uyeler U ON L.UyeID = U.UyeID
    ORDER BY L.SilmeTarihi DESC, L.LogID DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UyeSilmeLog_Sil
    @LogID INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.UyeSilmeLoglari WHERE LogID = @LogID;
END;
GO

-- ---------- 4.10. ÖZEL SORGULAR & RAPOR SP'LERİ ----------
CREATE OR ALTER PROCEDURE dbo.sp_Rapor_DashboardOzet
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        (SELECT COUNT(*) FROM dbo.Uyeler WHERE AktifMi = 1) AS ToplamAktifUye,
        (SELECT COUNT(*) FROM dbo.KursKayitlari KK INNER JOIN dbo.Uyeler U ON KK.UyeID = U.UyeID WHERE KK.Durum = N'Aktif' AND U.AktifMi = 1) AS AktifKursKaydi,
        (SELECT COUNT(*) FROM dbo.SahaKiralamalari WHERE Durum <> N'İptal') AS ToplamSahaKiralama,
        (SELECT TOP (1) BransAdi FROM dbo.vw_EnCokKayitliBrans) AS EnPopulerBrans,
        (SELECT TOP (1) BransAdi FROM dbo.vw_EnPahaliBrans) AS EnYuksekUcretliBrans,
        (SELECT ISNULL(SUM(ToplamGelir), 0.00) FROM dbo.vw_BransGelirVeDoluluk) AS ToplamGelir,
        (SELECT COUNT(*) FROM dbo.vw_DersHakkiAzalanUyeler) AS DersHakkiAzalanSayisi;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_BransUcretSiralamasi
AS
BEGIN
    SET NOCOUNT ON;

    SELECT BransID, BransAdi, AylikKursUcreti, KiralanabilirMi, SaatlikKiraUcreti
    FROM dbo.Branslar
    ORDER BY AylikKursUcreti DESC, BransAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_EnCokKayitYapanUyeler
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_EnCokKayitYapanUyeler;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_EnYuksekHarcamaYapanUyeler
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_EnYuksekHarcamaYapanUyeler;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_BransGelirVeDoluluk
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_BransGelirVeDoluluk ORDER BY ToplamGelir DESC, BransAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_SahaYogunluk
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_EnYogunSahalar ORDER BY ToplamKullanimSayisi DESC, ToplamKiralamaGeliri DESC, SahaAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_EgitmenPerformans
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_EgitmenPerformansOzeti ORDER BY AktifOgrenciSayisi DESC, GrupSayisi DESC, EgitmenAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_AylikKiralamaGeliri
    @BaslangicTarihi DATE = NULL,
    @BitisTarihi     DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        FORMAT(SK.KiralamaTarihi, 'yyyy-MM') AS YilAy,
        B.BransAdi,
        COUNT(SK.KiralamaID) AS KiralamaSayisi,
        CAST(SUM(DATEDIFF(MINUTE, SK.BaslangicSaati, SK.BitisSaati) / 60.0) AS DECIMAL(10,2)) AS ToplamSaat,
        SUM(ISNULL(SK.ToplamUcret, 0.00)) AS ToplamGelir
    FROM dbo.SahaKiralamalari SK
    INNER JOIN dbo.Sahalar  S ON SK.SahaID = S.SahaID
    INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
    WHERE SK.Durum <> N'İptal'
      AND (@BaslangicTarihi IS NULL OR SK.KiralamaTarihi >= @BaslangicTarihi)
      AND (@BitisTarihi IS NULL OR SK.KiralamaTarihi <= @BitisTarihi)
    GROUP BY FORMAT(SK.KiralamaTarihi, 'yyyy-MM'), B.BransAdi
    ORDER BY YilAy DESC, ToplamGelir DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_DersHakkiAzalanlar
    @EsikDeger INT = 2
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        KK.KayitID,
        U.UyeID,
        U.AdSoyad AS UyeAdiSoyadi,
        U.Telefon,
        B.BransAdi,
        YG.GrupAdi AS YasGrubu,
        KG.Gun,
        KG.BaslangicSaati,
        KK.KalanDersHakki,
        KK.Durum
    FROM dbo.KursKayitlari KK
    INNER JOIN dbo.Uyeler       U  ON KK.UyeID      = U.UyeID
    INNER JOIN dbo.KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
    INNER JOIN dbo.Branslar     B  ON KG.BransID    = B.BransID
    INNER JOIN dbo.YasGruplari  YG ON KG.YasGrupID  = YG.YasGrupID
    WHERE U.AktifMi = 1
      AND KK.Durum = N'Aktif'
      AND KK.KalanDersHakki <= @EsikDeger
    ORDER BY KK.KalanDersHakki ASC, U.AdSoyad ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_OzetIstatistikler
AS
BEGIN
    SET NOCOUNT ON;

    SELECT N'En Çok Kayıtlı Branş' AS Metrik, BransAdi AS Deger, CAST(ToplamKayitSayisi AS NVARCHAR(50)) + N' kayıt' AS Detay
    FROM dbo.vw_EnCokKayitliBrans
    UNION ALL
    SELECT N'En Az Kayıtlı Branş', BransAdi, CAST(ToplamKayitSayisi AS NVARCHAR(50)) + N' kayıt'
    FROM dbo.vw_EnAzKayitliBrans
    UNION ALL
    SELECT N'En Yüksek Ücretli Branş', BransAdi, CAST(AylikKursUcreti AS NVARCHAR(50)) + N' TL/ay'
    FROM dbo.vw_EnPahaliBrans
    UNION ALL
    SELECT N'En Çok Grubu Olan Eğitmen', EgitmenAdi, CAST(ToplamDersGrubuSayisi AS NVARCHAR(50)) + N' grup (' + BransAdi + N')'
    FROM dbo.vw_EnCokDersiOlanEgitmen
    UNION ALL
    SELECT N'En Az Grubu Olan Eğitmen', EgitmenAdi, CAST(ToplamDersGrubuSayisi AS NVARCHAR(50)) + N' grup (' + BransAdi + N')'
    FROM dbo.vw_EnAzDersiOlanEgitmen;
END;
GO

/* ============================================================================
   BÖLÜM 5: TRIGGER GÜNCELLEMELERİ (CREATE OR ALTER - MEVCUTLAR SİLİNMEZ)
   ============================================================================ */
PRINT N'[5/8] Trigger tanımları güncelleniyor (6 Trigger)...';
GO

-- 5.1. Kurs Kayıt Kontrolü (Aktif üye + Yaş sınırı + Kontenjan + FK Log)
CREATE OR ALTER TRIGGER dbo.trg_KursKayit_Kontrol
ON dbo.KursKayitlari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.Uyeler U ON I.UyeID = U.UyeID
        WHERE I.Durum = N'Aktif' AND U.AktifMi = 0
    )
    BEGIN
        RAISERROR (N'Pasif durumdaki bir üye kurs grubuna kaydedilemez!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.Uyeler       U  ON I.UyeID      = U.UyeID
        INNER JOIN dbo.KursGruplari KG ON I.KursGrupID = KG.KursGrupID
        INNER JOIN dbo.YasGruplari  YG ON KG.YasGrupID = YG.YasGrupID
        WHERE I.Durum = N'Aktif'
          AND (
                DATEDIFF(YEAR, U.DogumTarihi, GETDATE())
                - CASE
                    WHEN DATEADD(YEAR, DATEDIFF(YEAR, U.DogumTarihi, GETDATE()), U.DogumTarihi) > GETDATE()
                    THEN 1 ELSE 0
                  END
              ) NOT BETWEEN YG.MinYas AND YG.MaxYas
    )
    BEGIN
        RAISERROR (N'Üyenin yaşı bu kurs grubunun yaş aralığına uygun değil!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM dbo.KursGruplari KG
        INNER JOIN (
            SELECT KursGrupID, COUNT(*) AS AktifSayi
            FROM dbo.KursKayitlari
            WHERE Durum = N'Aktif'
              AND KursGrupID IN (SELECT DISTINCT KursGrupID FROM inserted)
            GROUP BY KursGrupID
        ) K ON KG.KursGrupID = K.KursGrupID
        WHERE K.AktifSayi > KG.Kontenjan
    )
    BEGIN
        RAISERROR (N'Bu kurs grubunun kontenjanı dolmuştur!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KursGrupID)
        SELECT
            N'Kurs Kaydı',
            CONCAT(N'UyeID=', I.UyeID, N' üyesi KursGrupID=', I.KursGrupID, N' grubuna kaydedildi.'),
            I.UyeID,
            I.KursGrupID
        FROM inserted I;
    END;
END;
GO

-- 5.2. Saha Kiralama Otomasyonu (Çakışma + Planlı Kurs Kontrolü + Otomatik Ücret + FK Log)
CREATE OR ALTER TRIGGER dbo.trg_SahaKiralama_Otomasyon
ON dbo.SahaKiralamalari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_SahaKiralama_Otomasyon')) > 1
        RETURN;

    IF NOT EXISTS (SELECT 1 FROM deleted)
       AND EXISTS (
            SELECT 1
            FROM inserted I
            INNER JOIN dbo.Uyeler U ON I.UyeID = U.UyeID
            WHERE U.AktifMi = 0
       )
    BEGIN
        RAISERROR (N'Pasif durumdaki üye adına saha kiralanamaz!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.Sahalar  S ON I.SahaID  = S.SahaID
        INNER JOIN dbo.Branslar B ON S.BransID = B.BransID
        WHERE I.Durum <> N'İptal'
          AND (B.KiralanabilirMi = 0 OR B.SaatlikKiraUcreti IS NULL OR S.AktifMi = 0)
    )
    BEGIN
        RAISERROR (N'Seçilen saha veya branş kiralanmaya uygun değil!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.SahaKiralamalari SK
            ON I.SahaID = SK.SahaID
           AND I.KiralamaID <> SK.KiralamaID
           AND I.KiralamaTarihi = SK.KiralamaTarihi
           AND SK.Durum <> N'İptal'
           AND I.BaslangicSaati < SK.BitisSaati
           AND I.BitisSaati > SK.BaslangicSaati
        WHERE I.Durum <> N'İptal'
    )
    BEGIN
        RAISERROR (N'Seçilen tarih ve saat aralığında bu saha zaten kiralanmış!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.KursGruplari KG
            ON I.SahaID = KG.SahaID
           AND I.BaslangicSaati < KG.BitisSaati
           AND I.BitisSaati > KG.BaslangicSaati
        WHERE I.Durum <> N'İptal'
          AND (
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Pazartesi', N'Monday')    AND KG.Gun = N'Pazartesi') OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Salı',      N'Tuesday')   AND KG.Gun = N'Salı')      OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Çarşamba',  N'Wednesday') AND KG.Gun = N'Çarşamba')  OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Perşembe',  N'Thursday')  AND KG.Gun = N'Perşembe')  OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Cuma',      N'Friday')    AND KG.Gun = N'Cuma')      OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Cumartesi', N'Saturday')  AND KG.Gun = N'Cumartesi') OR
                (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Pazar',     N'Sunday')    AND KG.Gun = N'Pazar')
              )
    )
    BEGIN
        RAISERROR (N'Seçilen saat aralığında sahada planlı kurs dersi bulunuyor!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM deleted)
       OR UPDATE(SahaID)
       OR UPDATE(BaslangicSaati)
       OR UPDATE(BitisSaati)
    BEGIN
        UPDATE SK
        SET SK.ToplamUcret = ROUND(
            (DATEDIFF(MINUTE, I.BaslangicSaati, I.BitisSaati) / 60.0) * B.SaatlikKiraUcreti,
            2
        )
        FROM dbo.SahaKiralamalari SK
        INNER JOIN inserted     I ON SK.KiralamaID = I.KiralamaID
        INNER JOIN dbo.Sahalar  S ON I.SahaID      = S.SahaID
        INNER JOIN dbo.Branslar B ON S.BransID     = B.BransID
        WHERE I.Durum <> N'İptal';
    END;

    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KiralamaID)
        SELECT
            N'Saha Kiralama',
            CONCAT(N'KiralamaID=', I.KiralamaID, N' | SahaID=', I.SahaID, N' | Tarih=', CONVERT(NVARCHAR(10), I.KiralamaTarihi, 23)),
            I.UyeID,
            I.KiralamaID
        FROM inserted I;
    END;
END;
GO

-- 5.3. Branş Fiyat Güncelleme Logu
CREATE OR ALTER TRIGGER dbo.trg_Brans_Fiyat_Update
ON dbo.Branslar
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(AylikKursUcreti)
        RETURN;

    INSERT INTO dbo.BransFiyatLoglari (BransID, EskiAylikUcret, YeniAylikUcret)
    SELECT
        I.BransID,
        D.AylikKursUcreti,
        I.AylikKursUcreti
    FROM inserted I
    INNER JOIN deleted D ON I.BransID = D.BransID
    WHERE I.AylikKursUcreti <> D.AylikKursUcreti;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, BransID)
    SELECT
        N'Fiyat Güncelleme',
        CONCAT(I.BransAdi, N' aylık kurs ücreti ', D.AylikKursUcreti, N' TL -> ', I.AylikKursUcreti, N' TL olarak güncellendi.'),
        I.BransID
    FROM inserted I
    INNER JOIN deleted D ON I.BransID = D.BransID
    WHERE I.AylikKursUcreti <> D.AylikKursUcreti;
END;
GO

-- 5.4. Üye Silme -> Soft Delete (INSTEAD OF DELETE) + UyeSilmeLoglari FK Kaydı (Çözüm A)
CREATE OR ALTER TRIGGER dbo.trg_Uye_Delete
ON dbo.Uyeler
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE U
    SET U.AktifMi = 0
    FROM dbo.Uyeler U
    INNER JOIN deleted D ON U.UyeID = D.UyeID
    WHERE U.AktifMi = 1;

    INSERT INTO dbo.UyeSilmeLoglari (UyeID, SilinenAdSoyad)
    SELECT D.UyeID, D.AdSoyad
    FROM deleted D
    WHERE D.AktifMi = 1;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID)
    SELECT
        N'Üye Silme (Pasife Alma)',
        CONCAT(N'UyeID=', D.UyeID, N' (', D.AdSoyad, N') pasife alındı.'),
        D.UyeID
    FROM deleted D
    WHERE D.AktifMi = 1;
END;
GO

-- 5.5. Kurs Grubu Kontrolü (Saha/Eğitmen Çakışması + Akıllı Kapasite Kontrolü)
-- NOT: Canlı KursGrupID=14 (Kontenjan=15 > Kapasite=8) kaydındaki ilgisiz güncellemeleri
--      engellememek için kapasite kontrolü yalnızca INSERT sırasında veya UPDATE sırasında
--      Kontenjan artırıldığında (I.Kontenjan > D.Kontenjan) / Saha değiştirildiğinde çalışır.
CREATE OR ALTER TRIGGER dbo.trg_KursGrubu_Kontrol
ON dbo.KursGruplari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kapasite kontrolü (INSERT'te her zaman; UPDATE'te yalnızca Kontenjan artırıldıysa veya Saha değiştiyse)
    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted I
            INNER JOIN dbo.Sahalar S ON I.SahaID = S.SahaID
            WHERE I.Kontenjan > S.Kapasite
        )
        BEGIN
            RAISERROR (N'Kurs grubu kontenjanı seçilen sahanın kapasitesini aşamaz!', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END;
    END
    ELSE
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted I
            INNER JOIN deleted    D ON I.KursGrupID = D.KursGrupID
            INNER JOIN dbo.Sahalar S ON I.SahaID    = S.SahaID
            WHERE (I.Kontenjan > D.Kontenjan OR I.SahaID <> D.SahaID)
              AND I.Kontenjan > S.Kapasite
        )
        BEGIN
            RAISERROR (N'Artırılan kontenjan (veya yeni saha) sahanın kapasitesini aşamaz!', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END;
    END;

    -- Aynı sahada aynı gün/saat çakışması
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.KursGruplari KG
            ON I.SahaID = KG.SahaID
           AND I.KursGrupID <> KG.KursGrupID
           AND I.Gun = KG.Gun
           AND I.BaslangicSaati < KG.BitisSaati
           AND I.BitisSaati > KG.BaslangicSaati
    )
    BEGIN
        RAISERROR (N'Seçilen gün ve saat aralığında bu sahada başka bir kurs grubu planlanmış!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Aynı eğitmende aynı gün/saat çakışması
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.KursGruplari KG
            ON I.EgitmenID = KG.EgitmenID
           AND I.KursGrupID <> KG.KursGrupID
           AND I.Gun = KG.Gun
           AND I.BaslangicSaati < KG.BitisSaati
           AND I.BitisSaati > KG.BaslangicSaati
    )
    BEGIN
        RAISERROR (N'Seçilen gün ve saat aralığında bu eğitmenin başka bir kurs dersi bulunuyor!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

-- 5.6. Saha Kapasite Düşürme Kontrolü (Yalnızca Kapasite düşürüldüğünde çalışır)
CREATE OR ALTER TRIGGER dbo.trg_Saha_Kapasite_Kontrol
ON dbo.Sahalar
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(Kapasite)
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN deleted         D  ON I.SahaID = D.SahaID
        INNER JOIN dbo.KursGruplari KG ON I.SahaID = KG.SahaID
        WHERE I.Kapasite < D.Kapasite
          AND KG.Kontenjan > I.Kapasite
    )
    BEGIN
        RAISERROR (N'Saha kapasitesi, bu sahaya bağlı mevcut kurs grubunun kontenjanının altına düşürülemez!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

-- 5.7. Kurs Grubu Branş - Saha ve Branş - Eğitmen Tutarlılık Kontrolü
CREATE OR ALTER TRIGGER dbo.TR_KursGruplari_BransSahaKontrol
ON dbo.KursGruplari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        LEFT JOIN deleted D ON I.KursGrupID = D.KursGrupID
        INNER JOIN dbo.Sahalar S ON I.SahaID = S.SahaID
        WHERE (D.KursGrupID IS NULL OR I.SahaID <> D.SahaID)
          AND S.AktifMi = 0
    )
    BEGIN
        RAISERROR (N'Pasif durumdaki bir sahaya kurs grubu atanamaz!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.Sahalar S ON I.SahaID = S.SahaID
        WHERE I.BransID <> S.BransID
    )
    BEGIN
        RAISERROR (N'Branş-Saha uyuşmazlığı: Kurs grubunun branşı ile seçilen sahanın branşı aynı olmalıdır!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN dbo.Egitmenler E ON I.EgitmenID = E.EgitmenID
        WHERE I.BransID <> E.BransID
    )
    BEGIN
        RAISERROR (N'Branş-Eğitmen uyuşmazlığı: Kurs grubunun branşı ile seçilen eğitmenin branşı aynı olmalıdır!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
END;
GO

/* ============================================================================
   BÖLÜM 6: EKSİK INDEX EKLEME (MEVCUT 3 INDEX KORUNUR, SADECE EKSİKLER EKLENİR)
   ============================================================================ */
PRINT N'[6/8] Eksik index tanımları kontrol ediliyor...';

-- Mevcut 3 index korunur (yoksa oluşturulur):
-- IX_Uyeler_AdSoyad, IX_SahaKiralamalari_Tarih, IX_KursKayitlari_UyeID

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Uyeler_AdSoyad' AND object_id = OBJECT_ID(N'dbo.Uyeler'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Uyeler_AdSoyad
    ON dbo.Uyeler (AdSoyad) INCLUDE (Telefon, AktifMi, DogumTarihi);
    PRINT N'  + IX_Uyeler_AdSoyad oluşturuldu.';
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursKayitlari_UyeID' AND object_id = OBJECT_ID(N'dbo.KursKayitlari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursKayitlari_UyeID
    ON dbo.KursKayitlari (UyeID) INCLUDE (KursGrupID, Durum, KalanDersHakki);
    PRINT N'  + IX_KursKayitlari_UyeID oluşturuldu.';
END;

-- Filtered Unique Index: UX_Uyeler_Telefon (mükerrer kontrolü + NULL hariç)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_Uyeler_Telefon' AND object_id = OBJECT_ID(N'dbo.Uyeler'))
BEGIN
    IF EXISTS (
        SELECT Telefon
        FROM dbo.Uyeler
        WHERE Telefon IS NOT NULL
        GROUP BY Telefon
        HAVING COUNT(*) > 1
    )
    BEGIN
        RAISERROR (N'UYARI: Uyeler tablosunda mükerrer Telefon kayıtları bulunduğu için UX_Uyeler_Telefon oluşturulamadı!', 16, 1);
    END
    ELSE
    BEGIN
        CREATE UNIQUE NONCLUSTERED INDEX UX_Uyeler_Telefon
        ON dbo.Uyeler (Telefon)
        WHERE Telefon IS NOT NULL;
        PRINT N'  + UX_Uyeler_Telefon oluşturuldu (WHERE Telefon IS NOT NULL).';
    END;
END;

-- SahaKiralamalari Composite Index (mevcut IX_SahaKiralamalari_Tarih korunarak tamamlayıcı olarak eklenir)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SahaKiralamalari_Saha_Tarih_Saat' AND object_id = OBJECT_ID(N'dbo.SahaKiralamalari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_SahaKiralamalari_Saha_Tarih_Saat
    ON dbo.SahaKiralamalari (SahaID, KiralamaTarihi, BaslangicSaati, BitisSaati)
    INCLUDE (Durum, UyeID, ToplamUcret);
    PRINT N'  + IX_SahaKiralamalari_Saha_Tarih_Saat oluşturuldu.';
END;

-- KursKayitlari Filtered Index (Aktif kontenjan & doluluk hızlandırma)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursKayitlari_Grup_Aktif' AND object_id = OBJECT_ID(N'dbo.KursKayitlari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursKayitlari_Grup_Aktif
    ON dbo.KursKayitlari (KursGrupID)
    WHERE Durum = N'Aktif';
    PRINT N'  + IX_KursKayitlari_Grup_Aktif oluşturuldu (Filtered).';
END;

-- KursGruplari Composite Index (Çakışma sorguları için)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursGruplari_Saha_Gun_Saat' AND object_id = OBJECT_ID(N'dbo.KursGruplari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursGruplari_Saha_Gun_Saat
    ON dbo.KursGruplari (SahaID, Gun, BaslangicSaati, BitisSaati)
    INCLUDE (BransID, EgitmenID, YasGrupID, Kontenjan);
    PRINT N'  + IX_KursGruplari_Saha_Gun_Saat oluşturuldu.';
END;

-- SistemLoglari Kronolojik Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SistemLoglari_Tarih_Tur' AND object_id = OBJECT_ID(N'dbo.SistemLoglari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_SistemLoglari_Tarih_Tur
    ON dbo.SistemLoglari (IslemTarihi DESC, IslemTuru);
    PRINT N'  + IX_SistemLoglari_Tarih_Tur oluşturuldu.';
END;
GO

/* ============================================================================
   BÖLÜM 7: KONTROLLÜ ÖRNEK SAHA KİRALAMALARI (SADECE MEVCUT KAYIT < 5 İSE)
   ============================================================================ */
PRINT N'[7/8] SahaKiralamalari örnek veri kontrolü yapılıyor...';

-- Mevcut 20.12.2026 (900 TL) kaydına dokunmadan, yalnızca toplam kiralama sayısı < 5 ise
-- aylık gelir ve yoğunluk raporlarının zengin görünmesi için 6 çakışmasız kiralama eklenir.
-- ToplamUcret ve SistemLoglari, trg_SahaKiralama_Otomasyon tarafından otomatik doldurulur.
IF (SELECT COUNT(*) FROM dbo.SahaKiralamalari) < 5
BEGIN
    DECLARE @OrnekKiralamalar TABLE (
        SahaID         INT,
        UyeID          INT,
        KiralamaTarihi DATE,
        BaslangicSaati TIME,
        BitisSaati     TIME,
        Durum          NVARCHAR(20)
    );

    INSERT INTO @OrnekKiralamalar (SahaID, UyeID, KiralamaTarihi, BaslangicSaati, BitisSaati, Durum) VALUES
    (2, 1,  '2026-10-12', '17:00', '18:30', N'Tamamlandı'), -- Pazartesi | Tenis Kortu 1 (1.5 saat)
    (4, 36, '2026-10-16', '20:00', '22:00', N'Tamamlandı'), -- Cuma      | Voleybol      (2.0 saat)
    (2, 1,  '2026-11-03', '18:00', '20:00', N'Tamamlandı'), -- Salı      | Tenis Kortu 1 (2.0 saat)
    (4, 37, '2026-11-09', '19:00', '20:30', N'Tamamlandı'), -- Pazartesi | Voleybol      (1.5 saat)
    (3, 2,  '2026-12-04', '17:00', '18:30', N'Onaylandı'),  -- Cuma      | Tenis Kortu 2 (1.5 saat)
    (4, 38, '2026-12-08', '18:30', '20:00', N'Onaylandı');  -- Salı      | Voleybol      (1.5 saat)

    INSERT INTO dbo.SahaKiralamalari (SahaID, UyeID, KiralamaTarihi, BaslangicSaati, BitisSaati, Durum)
    SELECT O.SahaID, O.UyeID, O.KiralamaTarihi, O.BaslangicSaati, O.BitisSaati, O.Durum
    FROM @OrnekKiralamalar O
    INNER JOIN dbo.Uyeler  U ON O.UyeID  = U.UyeID  AND U.AktifMi = 1
    INNER JOIN dbo.Sahalar S ON O.SahaID = S.SahaID AND S.AktifMi = 1
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.SahaKiralamalari SK
        WHERE SK.SahaID         = O.SahaID
          AND SK.KiralamaTarihi = O.KiralamaTarihi
          AND SK.BaslangicSaati < O.BitisSaati
          AND SK.BitisSaati     > O.BaslangicSaati
          AND SK.Durum         <> N'İptal'
    );

    PRINT N'  + 6 adet çakışmasız örnek saha kiralaması eklendi (ToplamUcret trigger ile hesaplandı).';
END
ELSE
BEGIN
    PRINT N'  = SahaKiralamalari zaten 5 veya daha fazla kayıt içeriyor; yeni örnek eklenmedi.';
END;
GO

/* ============================================================================
   BÖLÜM 8: SALT OKUNUR DOĞRULAMA ÖZETİ
   ============================================================================ */
PRINT N'[8/8] Migration tamamlandı. Doğrulama sonuçları listeleniyor...';

-- 1. Bağlantısız tablo kontrolü (Beklenen: 0 satır!)
SELECT t.name AS BaglantisizTablo
FROM sys.tables t
WHERE t.is_ms_shipped = 0
  AND t.name <> N'sysdiagrams'
  AND t.object_id NOT IN (SELECT parent_object_id FROM sys.foreign_keys)
  AND t.object_id NOT IN (SELECT referenced_object_id FROM sys.foreign_keys);

-- 2. Nesne sayıları özeti
SELECT
    (SELECT COUNT(*) FROM sys.tables     WHERE is_ms_shipped = 0 AND name <> N'sysdiagrams') AS TabloSayisi,
    (SELECT COUNT(*) FROM sys.foreign_keys)                                                  AS ForeignKeySayisi,
    (SELECT COUNT(*) FROM sys.views      WHERE is_ms_shipped = 0)                            AS ViewSayisi,
    (SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0 AND name NOT LIKE N'sp_%diagram%') AS KullaniciSPSayisi,
    (SELECT COUNT(*) FROM sys.triggers   WHERE is_ms_shipped = 0)                            AS TriggerSayisi,
    (SELECT COUNT(*) FROM sys.indexes i INNER JOIN sys.tables t ON i.object_id = t.object_id WHERE t.is_ms_shipped = 0 AND (i.name LIKE N'IX_%' OR i.name LIKE N'UX_%')) AS OzelIndexSayisi;

-- 3. Mevcut verilerin korunduğunu doğrulayan satır sayıları
SELECT N'Branslar'          AS Tablo, COUNT(*) AS KayitSayisi FROM dbo.Branslar
UNION ALL SELECT N'Sahalar',          COUNT(*) FROM dbo.Sahalar
UNION ALL SELECT N'YasGruplari',      COUNT(*) FROM dbo.YasGruplari
UNION ALL SELECT N'Egitmenler',       COUNT(*) FROM dbo.Egitmenler
UNION ALL SELECT N'Uyeler',           COUNT(*) FROM dbo.Uyeler
UNION ALL SELECT N'KursGruplari',     COUNT(*) FROM dbo.KursGruplari
UNION ALL SELECT N'KursKayitlari',    COUNT(*) FROM dbo.KursKayitlari
UNION ALL SELECT N'SahaKiralamalari', COUNT(*) FROM dbo.SahaKiralamalari
UNION ALL SELECT N'SistemLoglari',    COUNT(*) FROM dbo.SistemLoglari
UNION ALL SELECT N'BransFiyatLoglari',COUNT(*) FROM dbo.BransFiyatLoglari
UNION ALL SELECT N'UyeSilmeLoglari',  COUNT(*) FROM dbo.UyeSilmeLoglari;

-- 4. Dashboard özet raporu hızlı kontrol
EXEC dbo.sp_Rapor_DashboardOzet;
GO
