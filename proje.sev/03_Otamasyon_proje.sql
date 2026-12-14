USE SporKursMerkeziDB;
GO

-- 1. Trigger: Kurs Kaydında Yaş Sınırı ve Kontenjan Kontrolü
CREATE TRIGGER trg_KursKayit_Kontrol
ON KursKayitlari
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Yaş sınırı kontrolü
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN Uyeler U ON I.UyeID = U.UyeID
        INNER JOIN KursGruplari KG ON I.KursGrupID = KG.KursGrupID
        INNER JOIN YasGruplari YG ON KG.YasGrupID = YG.YasGrupID
        WHERE
            DATEDIFF(YEAR, U.DogumTarihi, GETDATE())
            - CASE
                WHEN DATEADD(YEAR, DATEDIFF(YEAR, U.DogumTarihi, GETDATE()), U.DogumTarihi) > GETDATE()
                THEN 1 ELSE 0
              END NOT BETWEEN YG.MinYas AND YG.MaxYas
    )
    BEGIN
        RAISERROR (N'Üyenin yaşı bu kurs grubunun yaş aralığına uygun değil!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Kontenjan kontrolü
    IF EXISTS (
        SELECT 1
        FROM KursGruplari KG
        INNER JOIN (
            SELECT KursGrupID, COUNT(*) AS AktifSayi
            FROM KursKayitlari
            WHERE Durum = N'Aktif'
            GROUP BY KursGrupID
        ) K ON KG.KursGrupID = K.KursGrupID
        WHERE K.AktifSayi > KG.Kontenjan
    )
    BEGIN
        RAISERROR (N'Bu kurs grubunun kontenjanı dolmuştur!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Başarılı kayıt logu
    INSERT INTO SistemLoglari (IslemTuru, Aciklama)
    SELECT
        N'Kurs Kaydı',
        CONCAT(N'UyeID=', I.UyeID, N' üyesi KursGrupID=', I.KursGrupID, N' grubuna kaydedildi.')
    FROM inserted I;
END;
GO

-- 2. Trigger: Saha Kiralamada Çakışma Kontrolü ve Otomatik Ücret Hesaplama
CREATE TRIGGER trg_SahaKiralama_Otomasyon
ON SahaKiralamalari
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Sadece kiralanabilir sahalar (Tenis ve Voleybol) kiralanabilir
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN Sahalar S ON I.SahaID = S.SahaID
        INNER JOIN Branslar B ON S.BransID = B.BransID
        WHERE B.KiralanabilirMi = 0 OR B.SaatlikKiraUcreti IS NULL OR S.AktifMi = 0
    )
    BEGIN
        RAISERROR (N'Seçilen saha veya branş kiralanmaya uygun değil!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Başka bir kiralama ile saat çakışması kontrolü
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN SahaKiralamalari SK
            ON I.SahaID = SK.SahaID
           AND I.KiralamaID <> SK.KiralamaID
           AND I.KiralamaTarihi = SK.KiralamaTarihi
           AND SK.Durum <> N'İptal'
           AND I.BaslangicSaati < SK.BitisSaati
           AND I.BitisSaati > SK.BaslangicSaati
    )
    BEGIN
        RAISERROR (N'Seçilen tarih ve saat aralığında bu saha zaten kiralanmış!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- O gün ve saatte sahada planlı kurs dersi var mı kontrolü
    IF EXISTS (
        SELECT 1
        FROM inserted I
        INNER JOIN KursGruplari KG
            ON I.SahaID = KG.SahaID
           AND I.BaslangicSaati < KG.BitisSaati
           AND I.BitisSaati > KG.BaslangicSaati
        WHERE
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Pazartesi', N'Monday')    AND KG.Gun = N'Pazartesi') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Salı', N'Tuesday')        AND KG.Gun = N'Salı') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Çarşamba', N'Wednesday')  AND KG.Gun = N'Çarşamba') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Perşembe', N'Thursday')   AND KG.Gun = N'Perşembe') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Cuma', N'Friday')         AND KG.Gun = N'Cuma') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Cumartesi', N'Saturday')  AND KG.Gun = N'Cumartesi') OR
            (DATENAME(WEEKDAY, I.KiralamaTarihi) IN (N'Pazar', N'Sunday')        AND KG.Gun = N'Pazar')
    )
    BEGIN
        RAISERROR (N'Seçilen saat aralığında sahada planlı kurs dersi bulunuyor!', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Toplam ücreti saat farkına göre otomatik hesapla
    UPDATE SK
    SET SK.ToplamUcret = ROUND(
        (DATEDIFF(MINUTE, I.BaslangicSaati, I.BitisSaati) / 60.0) * B.SaatlikKiraUcreti,
        2
    )
    FROM SahaKiralamalari SK
    INNER JOIN inserted I ON SK.KiralamaID = I.KiralamaID
    INNER JOIN Sahalar S ON I.SahaID = S.SahaID
    INNER JOIN Branslar B ON S.BransID = B.BransID;

    -- Kiralama logu
    INSERT INTO SistemLoglari (IslemTuru, Aciklama)
    SELECT
        N'Saha Kiralama',
        CONCAT(N'KiralamaID=', I.KiralamaID, N' | SahaID=', I.SahaID, N' | Tarih=', CONVERT(NVARCHAR(10), I.KiralamaTarihi, 23))
    FROM inserted I;
END;
GO

-- 3. Stored Procedure: Ders Katılımı ve Kalan Ders Hakkı Düşürme
CREATE PROCEDURE sp_DersKatilimiIsle
    @KayitID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MevcutHak INT;
    DECLARE @Durum NVARCHAR(20);
    DECLARE @UyeID INT;

    SELECT
        @MevcutHak = KalanDersHakki,
        @Durum = Durum,
        @UyeID = UyeID
    FROM KursKayitlari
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

    UPDATE KursKayitlari
    SET
        KalanDersHakki = @MevcutHak,
        Durum = CASE WHEN @MevcutHak = 0 THEN N'Tamamlandı' ELSE N'Aktif' END
    WHERE KayitID = @KayitID;

    INSERT INTO SistemLoglari (IslemTuru, Aciklama)
    VALUES (
        N'Ders Katılımı',
        CONCAT(N'KayitID=', @KayitID, N' (UyeID=', @UyeID, N') için 1 ders düşüldü. Kalan hak: ', @MevcutHak)
    );
END;
GO

-- 4. View: Hangi Üye Hangi Branş ve Eğitmenden Ders Alıyor?
CREATE VIEW vw_UyeDersDetaylari
AS
SELECT 
    U.UyeID,
    U.AdSoyad AS UyeAdiSoyadi,
    B.BransAdi,
    YG.GrupAdi AS YasGrubu,
    E.AdSoyad AS EgitmenAdiSoyadi,
    KG.Gun,
    KG.BaslangicSaati,
    KG.BitisSaati,
    S.SahaAdi,
    KK.KalanDersHakki,
    KK.Durum
FROM KursKayitlari KK
INNER JOIN Uyeler U ON KK.UyeID = U.UyeID
INNER JOIN KursGruplari KG ON KK.KursGrupID = KG.KursGrupID
INNER JOIN Branslar B ON KG.BransID = B.BransID
INNER JOIN Egitmenler E ON KG.EgitmenID = E.EgitmenID
INNER JOIN YasGruplari YG ON KG.YasGrupID = YG.YasGrupID
INNER JOIN Sahalar S ON KG.SahaID = S.SahaID;
GO