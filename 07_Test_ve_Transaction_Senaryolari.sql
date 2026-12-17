/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 07_Test_ve_Transaction_Senaryolari.sql
   AÇIKLAMA: Tüm VTYS gereksinimlerini (ilişkiler, SP, trigger, index, özel
             sorgular, soft delete ve TRANSACTION ROLLBACK/COMMIT) doğrulayan
             uçtan uca test script'i.
   ============================================================================ */

USE SporKursMerkeziDB;
GO

PRINT N'=== 1. ŞEMA VE İLİŞKİ DOĞRULAMASI (11/11 TABLO BAĞLI OLMALI) ===';

-- Toplam tablo sayısı (Beklenen: 11)
SELECT COUNT(*) AS ToplamTabloSayisi FROM sys.tables WHERE is_ms_shipped = 0 AND name <> N'sysdiagrams';

-- Hiçbir FK ilişkisi olmayan bağlantısız tablo kontrolü (Beklenen: 0 satır!)
SELECT t.name AS BaglantisizTablo
FROM sys.tables t
WHERE t.is_ms_shipped = 0
  AND t.name <> N'sysdiagrams'
  AND t.object_id NOT IN (SELECT parent_object_id FROM sys.foreign_keys)
  AND t.object_id NOT IN (SELECT referenced_object_id FROM sys.foreign_keys);

-- Nesne envanter özeti
SELECT
    (SELECT COUNT(*) FROM sys.tables     WHERE is_ms_shipped = 0 AND name <> N'sysdiagrams') AS TabloSayisi,
    (SELECT COUNT(*) FROM sys.views      WHERE is_ms_shipped = 0) AS ViewSayisi,
    (SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0 AND name NOT LIKE N'sp_%diagram%') AS StoredProcedureSayisi,
    (SELECT COUNT(*) FROM sys.triggers   WHERE is_ms_shipped = 0) AS TriggerSayisi,
    (SELECT COUNT(*) FROM sys.indexes i INNER JOIN sys.tables t ON i.object_id = t.object_id WHERE t.is_ms_shipped = 0 AND (i.name LIKE N'IX_%' OR i.name LIKE N'UX_%')) AS OzelIndexSayisi;
GO

PRINT N'=== 2. TRIGGER TESTİ: YAŞ SINIRI ENGELİ (BEKLENEN: HATA YAKALANIR) ===';
BEGIN TRY
    -- UyeID=1 (Yetişkin, 2006 doğumlu) -> KursGrupID=1 (Çocuk Yüzme 6-11 yaş)
    EXEC dbo.sp_KursKaydi_Ekle @KursGrupID = 1, @UyeID = 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'Beklenen yaş sınırı hatası yakalandı: ' + ERROR_MESSAGE();
END CATCH;
GO

PRINT N'=== 3. TRIGGER TESTİ: PLANLI KURS DERSİYLE SAHA ÇAKIŞMASI (BEKLENEN: HATA YAKALANIR) ===';
BEGIN TRY
    -- Tenis Kortu 2 (SahaID=3) üzerinde Çarşamba 19:00-20:30 planlı Yetişkin Tenis dersi var.
    -- 2026-12-23 Çarşamba günü 19:30-20:30 kiralaması engellenmeli!
    EXEC dbo.sp_SahaKiralama_Ekle
        @SahaID = 3,
        @UyeID = 1,
        @KiralamaTarihi = '2026-12-23',
        @BaslangicSaati = '19:30',
        @BitisSaati = '20:30';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'Beklenen saha/kurs çakışması hatası yakalandı: ' + ERROR_MESSAGE();
END CATCH;
GO

PRINT N'=== 4. TRIGGER TESTİ: OTOMATİK KİRA ÜCRETİ HESABI (ROLLBACK İLE TEMİZ TEST) ===';
BEGIN TRANSACTION;
    EXEC dbo.sp_SahaKiralama_Ekle
        @SahaID = 2,                 -- Tenis Kortu 1 (450 TL/saat)
        @UyeID = 2,
        @KiralamaTarihi = '2026-12-29', -- Salı (çakışma yok)
        @BaslangicSaati = '14:00',
        @BitisSaati = '16:00';       -- 2 saat -> Beklenen ToplamUcret = 900.00 TL
ROLLBACK TRANSACTION;
GO

PRINT N'=== 5. SOFT DELETE (ÇÖZÜM A) + AKTİF/PASİF FİLTRE TESTİ (ROLLBACK İLE TEMİZ TEST) ===';
BEGIN TRANSACTION;
    -- UyeID=50 silindiğinde fiziksel silinmez, AktifMi=0 olur ve UyeSilmeLoglari'na düşer
    EXEC dbo.sp_Uye_Sil @UyeID = 50;

    -- Varsayılan listeleme (AktifMi=1) -> UyeID=50 gelmemeli (49 satır)
    SELECT COUNT(*) AS VarsayilanAktifUyeSayisi FROM dbo.Uyeler WHERE AktifMi = 1;

    -- Pasif üyeleri listeleme (@AktifMi = 0) -> UyeID=50 görünmeli
    EXEC dbo.sp_Uye_Listele @AktifMi = 0;

    -- UyeSilmeLoglari FK ile kaydedilmiş olmalı
    EXEC dbo.sp_UyeSilmeLog_Listele;
ROLLBACK TRANSACTION;
GO

PRINT N'=== 6. TRANSACTION ROLLBACK & COMMIT TESTİ (BRANŞ FİYAT LOGU) ===';
-- ÖRNEK 1: Fiyatı güncelleyip ROLLBACK ile geri alma
BEGIN TRANSACTION;
    EXEC dbo.sp_Brans_Guncelle
        @BransID = 1,
        @BransAdi = N'Yüzme',
        @KiralanabilirMi = 0,
        @SaatlikKiraUcreti = NULL,
        @AylikKursUcreti = 9999.00;

    SELECT BransID, BransAdi, AylikKursUcreti FROM dbo.Branslar WHERE BransID = 1;
    EXEC dbo.sp_BransFiyatLog_Listele @BransID = 1;
ROLLBACK TRANSACTION;

-- Geri alındığını doğrula (1800.00 TL ve log geri alınmış olmalı)
SELECT BransID, BransAdi, AylikKursUcreti FROM dbo.Branslar WHERE BransID = 1;
EXEC dbo.sp_BransFiyatLog_Listele @BransID = 1;

-- ÖRNEK 2 (OPSİYONEL - KALICI COMMIT):
-- NOT: Canlı veritabanında kalıcı +100 TL fiyat artışı ve 1 BransFiyatLoglari satırı
-- bırakmamak için yorum satırına alınmıştır. COMMIT testini canlıda kalıcı yapmak isterseniz
-- aşağıdaki bloğun yorumunu kaldırarak çalıştırabilirsiniz.
/*
BEGIN TRANSACTION;
    DECLARE @MevcutUcret DECIMAL(10,2) = (SELECT AylikKursUcreti FROM dbo.Branslar WHERE BransID = 1);
    DECLARE @YeniUcret   DECIMAL(10,2) = @MevcutUcret + 100.00;
    EXEC dbo.sp_Brans_Guncelle
        @BransID = 1,
        @BransAdi = N'Yüzme',
        @KiralanabilirMi = 0,
        @SaatlikKiraUcreti = NULL,
        @AylikKursUcreti = @YeniUcret;
COMMIT TRANSACTION;

EXEC dbo.sp_BransFiyatLog_Listele @BransID = 1;
*/
GO

PRINT N'=== 7. ÖZEL SORGULAR VE RAPOR SP DOĞRULAMASI ===';
EXEC dbo.sp_Rapor_DashboardOzet;
EXEC dbo.sp_Rapor_OzetIstatistikler;
EXEC dbo.sp_Rapor_BransUcretSiralamasi;
EXEC dbo.sp_Rapor_EnCokKayitYapanUyeler;
EXEC dbo.sp_Rapor_EnYuksekHarcamaYapanUyeler;
EXEC dbo.sp_Rapor_BransGelirVeDoluluk;
EXEC dbo.sp_Rapor_SahaYogunluk;
EXEC dbo.sp_Rapor_EgitmenPerformans;
EXEC dbo.sp_Rapor_AylikKiralamaGeliri @BaslangicTarihi = '2026-10-01', @BitisTarihi = '2026-12-31';
EXEC dbo.sp_Rapor_DersHakkiAzalanlar @EsikDeger = 2;
GO
