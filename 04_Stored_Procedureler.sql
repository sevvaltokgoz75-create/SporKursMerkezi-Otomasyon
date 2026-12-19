/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 04_Stored_Procedureler.sql
   AÇIKLAMA: 11 tablonun tamamı için CRUD Stored Procedure'leri, iş kuralı SP'leri
             ve özel sorgu/rapor SP'leri.
   NOT     : Üye listeleme ve okuma SP'leri varsayılan olarak aktif üyeleri
             (AktifMi = 1) döndürür; pasif üyeler opsiyonel parametre ile
             görüntülenebilir.
   ============================================================================ */

USE SporKursMerkeziDB;
GO

/* ============================================================================
   1. BRANŞLAR CRUD SP'LERİ
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.sp_Brans_Ekle
    @BransAdi          NVARCHAR(50),
    @KiralanabilirMi   BIT,
    @SaatlikKiraUcreti DECIMAL(10,2) = NULL,
    @AylikKursUcreti   DECIMAL(10,2),
    @YeniBransID       INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @KiralanabilirMi = 0
        SET @SaatlikKiraUcreti = NULL;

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

    IF @KiralanabilirMi = 0
        SET @SaatlikKiraUcreti = NULL;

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

    UPDATE dbo.SistemLoglari SET BransID = NULL WHERE BransID = @BransID;
    DELETE FROM dbo.Branslar WHERE BransID = @BransID;
END;
GO

/* ============================================================================
   2. SAHALAR CRUD SP'LERİ
   ============================================================================ */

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

/* ============================================================================
   3. YAŞ GRUPLARI CRUD SP'LERİ
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.sp_YasGrubu_Ekle
    @GrupAdi        NVARCHAR(40),
    @MinYas         INT,
    @MaxYas         INT,
    @YeniYasGrupID  INT = NULL OUTPUT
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

/* ============================================================================
   4. EĞİTMENLER CRUD SP'LERİ
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.sp_Egitmen_Ekle
    @AdSoyad        NVARCHAR(80),
    @BransID        INT,
    @Telefon        NVARCHAR(15) = NULL,
    @YeniEgitmenID  INT = NULL OUTPUT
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

/* ============================================================================
   5. ÜYELER CRUD SP'LERİ (Varsayılan: Sadece Aktif Üyeler; Soft Delete Destekli)
   ============================================================================ */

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
    @AktifMi BIT          = 1   -- 1: Yalnızca aktif üyeler (varsayılan), 0: Yalnızca pasifler, NULL: Tümü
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
    ORDER BY U.AdSoyad ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Uye_Getir
    @UyeID            INT,
    @PasifleriDahilEt BIT = 0   -- Varsayılan 0: Sadece aktif üye getirilir; 1: Pasif üye de getirilir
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

/* ============================================================================
   6. KURS GRUPLARI CRUD SP'LERİ
   ============================================================================ */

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
        S.Kapasite,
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

/* ============================================================================
   7. KURS KAYITLARI CRUD + İŞ KURALI SP'LERİ
   ============================================================================ */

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

    SELECT *
    FROM dbo.vw_UyeDersDetaylari
    WHERE KayitID = @KayitID;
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

    UPDATE dbo.KursKayitlari
    SET Durum = N'İptal'
    WHERE KayitID = @KayitID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KursGrupID)
    VALUES (
        N'Kurs Kaydı İptali',
        CONCAT(N'KayitID=', @KayitID, N' iptal edildi.'),
        @UyeID,
        @KursGrupID
    );
END;
GO

-- İş Kuralı SP: Ders Katılımı ve Kalan Ders Hakkı Düşürme (Mevcut SP - FK log desteğiyle)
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

/* ============================================================================
   8. SAHA KİRAMALARI CRUD + İŞ KURALI SP'LERİ
   ============================================================================ */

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
    @SahaID          INT,
    @UyeID           INT,
    @KiralamaTarihi  DATE,
    @BaslangicSaati  TIME,
    @BitisSaati      TIME,
    @YeniKiralamaID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- ToplamUcret, trg_SahaKiralama_Otomasyon tarafından otomatik hesaplanır.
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

    UPDATE dbo.SahaKiralamalari
    SET Durum = N'İptal'
    WHERE KiralamaID = @KiralamaID;

    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID, KiralamaID)
    VALUES (
        N'Saha Kiralama İptali',
        CONCAT(N'KiralamaID=', @KiralamaID, N' iptal edildi.'),
        @UyeID,
        @KiralamaID
    );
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

    UPDATE dbo.SistemLoglari SET KiralamaID = NULL WHERE KiralamaID = @KiralamaID;
    DELETE FROM dbo.SahaKiralamalari WHERE KiralamaID = @KiralamaID;
END;
GO

/* ============================================================================
   9-11. LOG TABLOLARI SP'LERİ (SistemLoglari, BransFiyatLoglari, UyeSilmeLoglari)
   ============================================================================ */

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

    UPDATE dbo.SistemLoglari
    SET Aciklama = @Aciklama
    WHERE LogID = @LogID;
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

/* ============================================================================
   12. ÖZEL SORGULAR & RAPORLAMA SP'LERİ (C# %100 SP Kuralı İçin)
   ============================================================================ */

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

    SELECT
        BransID,
        BransAdi,
        AylikKursUcreti,
        KiralanabilirMi,
        SaatlikKiraUcreti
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

    SELECT *
    FROM dbo.vw_BransGelirVeDoluluk
    ORDER BY ToplamGelir DESC, BransAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_SahaYogunluk
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_EnYogunSahalar
    ORDER BY ToplamKullanimSayisi DESC, ToplamKiralamaGeliri DESC, SahaAdi ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Rapor_EgitmenPerformans
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_EgitmenPerformansOzeti
    ORDER BY AktifOgrenciSayisi DESC, GrupSayisi DESC, EgitmenAdi ASC;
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
