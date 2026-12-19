/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 05_Triggerlar.sql
   AÇIKLAMA: Modüler Trigger tanımları (ders gereksinimi değişebileceği için
             bağımsız dosyada tutulmuştur).
   İÇERİK  :
     1. trg_KursKayit_Kontrol      (KursKayitlari   - AFTER INSERT, UPDATE)
     2. trg_SahaKiralama_Otomasyon (SahaKiralamalari - AFTER INSERT, UPDATE)
     3. trg_Brans_Fiyat_Update     (Branslar        - AFTER UPDATE)
     4. trg_Uye_Delete             (Uyeler          - INSTEAD OF DELETE / Soft Delete)
     5. trg_KursGrubu_Kontrol             (KursGruplari    - AFTER INSERT, UPDATE)
     6. trg_Saha_Kapasite_Kontrol         (Sahalar         - AFTER UPDATE)
     7. TR_KursGruplari_BransSahaKontrol  (KursGruplari    - AFTER INSERT, UPDATE)
   ============================================================================ */

USE SporKursMerkeziDB;
GO

-- 1. Trigger: Kurs Kaydında Aktif Üye, Yaş Sınırı ve Kontenjan Kontrolü
CREATE OR ALTER TRIGGER dbo.trg_KursKayit_Kontrol
ON dbo.KursKayitlari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Pasif üye aktif kurs kaydı açamaz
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

    -- Yaş sınırı kontrolü (Aktif kayıtlar için)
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

    -- Kontenjan kontrolü (Yalnızca etkilenen gruplar için)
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

    -- Yeni kurs kaydı eklendiğinde FK'li SistemLoglari kaydı oluştur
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

-- 2. Trigger: Saha Kiralamada Çakışma Kontrolü ve Otomatik Ücret Hesaplama
CREATE OR ALTER TRIGGER dbo.trg_SahaKiralama_Otomasyon
ON dbo.SahaKiralamalari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kendi UPDATE çağrısında sonsuz döngüyü engelle
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'dbo.trg_SahaKiralama_Otomasyon')) > 1
        RETURN;

    -- Yeni kiralamada pasif üye kontrolü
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

    -- Yalnızca kiralanabilir branşlar ve aktif sahalar kiralanabilir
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

    -- Başka bir aktif/onaylı kiralama ile saat çakışması kontrolü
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

    -- O gün ve saatte sahada planlı kurs dersi var mı kontrolü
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

    -- Toplam ücreti saat farkına göre otomatik hesapla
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

    -- Yeni kiralama logu (FK'li)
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

-- 3. Trigger: Branş Aylık Fiyat Değişimi Loglama (inserted INNER JOIN deleted)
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

-- 4. Trigger: Üye Silme -> Soft Delete (AktifMi=0) + UyeSilmeLoglari FK Kaydı (Çözüm A)
CREATE OR ALTER TRIGGER dbo.trg_Uye_Delete
ON dbo.Uyeler
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Fiziksel silme yerine yalnızca aktif kayıtları pasife çek
    UPDATE U
    SET U.AktifMi = 0
    FROM dbo.Uyeler U
    INNER JOIN deleted D ON U.UyeID = D.UyeID
    WHERE U.AktifMi = 1;

    -- FK bütünlüğü korunarak UyeSilmeLoglari'na kayıt ekle
    INSERT INTO dbo.UyeSilmeLoglari (UyeID, SilinenAdSoyad)
    SELECT D.UyeID, D.AdSoyad
    FROM deleted D
    WHERE D.AktifMi = 1;

    -- SistemLoglari'na da özet kayıt ekle
    INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, UyeID)
    SELECT
        N'Üye Silme (Pasife Alma)',
        CONCAT(N'UyeID=', D.UyeID, N' (', D.AdSoyad, N') pasife alındı.'),
        D.UyeID
    FROM deleted D
    WHERE D.AktifMi = 1;
END;
GO

-- 5. Trigger: Kurs Grubu Kapasite ve Saha/Eğitmen Çakışma Kontrolü
CREATE OR ALTER TRIGGER dbo.trg_KursGrubu_Kontrol
ON dbo.KursGruplari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kapasite kontrolü (INSERT'te her zaman; UPDATE'te Kontenjan artırıldıysa veya Saha değiştiyse)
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

-- 6. Trigger: Saha Kapasite Düşürme Kontrolü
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

-- 7. Trigger: Kurs Grubu Branş - Saha ve Branş - Eğitmen Tutarlılık Kontrolü
CREATE OR ALTER TRIGGER dbo.TR_KursGruplari_BransSahaKontrol
ON dbo.KursGruplari
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Pasif sahaya yeni kurs grubu açılmasını veya sahanın pasif bir sahaya taşınmasını engelle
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

    -- Branş - Saha eşleşme kontrolü (Sahalar.BransID = KursGruplari.BransID)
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

    -- Branş - Eğitmen eşleşme kontrolü (Egitmenler.BransID = KursGruplari.BransID)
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
