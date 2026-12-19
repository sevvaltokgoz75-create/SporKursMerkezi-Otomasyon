/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 08_KursGruplari_Brans_Saha_Egitmen_Kontrol.sql
   AÇIKLAMA: Mevcut verileri silmeden KursGruplari için Branş-Saha ve
             Branş-Eğitmen tutarlılık kurallarını ekleyen idempotent migration.
             (CREATE OR ALTER ile sp_KursGrubu_Ekle, sp_KursGrubu_Guncelle ve
             TR_KursGruplari_BransSahaKontrol güncellenir.)
   ============================================================================ */

USE SporKursMerkeziDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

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

-- Salt okunur tutarlılık denetimi (mevcut hiçbir kayıt silinmez)
SELECT
    KG.KursGrupID,
    B.BransAdi       AS GrupBransi,
    S.SahaAdi,
    SB.BransAdi      AS SahaBransi,
    S.AktifMi        AS SahaAktifMi,
    E.AdSoyad        AS EgitmenAdi,
    EB.BransAdi      AS EgitmenBransi
FROM dbo.KursGruplari KG
INNER JOIN dbo.Branslar   B  ON KG.BransID  = B.BransID
INNER JOIN dbo.Sahalar    S  ON KG.SahaID   = S.SahaID
INNER JOIN dbo.Branslar   SB ON S.BransID   = SB.BransID
INNER JOIN dbo.Egitmenler E  ON KG.EgitmenID = E.EgitmenID
INNER JOIN dbo.Branslar   EB ON E.BransID   = EB.BransID
WHERE KG.BransID <> S.BransID
   OR KG.BransID <> E.BransID
   OR S.AktifMi = 0;
GO
