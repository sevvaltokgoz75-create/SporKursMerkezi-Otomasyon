/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 06_Indexler.sql
   AÇIKLAMA: Modüler Index tanımları (ders gereksinimi değişebileceği için
             bağımsız dosyada tutulmuştur). Tüm tanımlar tekrar çalıştırılabilir.
   İÇERİK  : 7 stratejik index (Covering, Unique, Composite ve Filtered).
   ============================================================================ */

USE SporKursMerkeziDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Üyeler: AdSoyad arama sorgularında Key Lookup'ı engelleyen Covering Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Uyeler_AdSoyad' AND object_id = OBJECT_ID(N'dbo.Uyeler'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Uyeler_AdSoyad
    ON dbo.Uyeler (AdSoyad)
    INCLUDE (Telefon, AktifMi, DogumTarihi);
END;
GO

-- 2. Üyeler: Aynı telefon numarasıyla mükerrer kaydı önleyen Filtered Unique Index (NULL hariç)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_Uyeler_Telefon' AND object_id = OBJECT_ID(N'dbo.Uyeler'))
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX UX_Uyeler_Telefon
    ON dbo.Uyeler (Telefon)
    WHERE Telefon IS NOT NULL;
END;
GO

-- 3. SahaKiralamalari: Tarih/saat çakışma kontrolü ve tarih aralıklı gelir raporları için Composite Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SahaKiralamalari_Saha_Tarih_Saat' AND object_id = OBJECT_ID(N'dbo.SahaKiralamalari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_SahaKiralamalari_Saha_Tarih_Saat
    ON dbo.SahaKiralamalari (SahaID, KiralamaTarihi, BaslangicSaati, BitisSaati)
    INCLUDE (Durum, UyeID, ToplamUcret);
END;
GO

-- 4. KursKayitlari: Üye bazlı kayıt ve harcama sorguları için Covering Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursKayitlari_UyeID' AND object_id = OBJECT_ID(N'dbo.KursKayitlari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursKayitlari_UyeID
    ON dbo.KursKayitlari (UyeID)
    INCLUDE (KursGrupID, Durum, KalanDersHakki);
END;
GO

-- 5. KursKayitlari: Yalnızca aktif kayıtları kapsayan Filtered Index (kontenjan & doluluk sorguları)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursKayitlari_Grup_Aktif' AND object_id = OBJECT_ID(N'dbo.KursKayitlari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursKayitlari_Grup_Aktif
    ON dbo.KursKayitlari (KursGrupID)
    WHERE Durum = N'Aktif';
END;
GO

-- 6. KursGruplari: Saha/gün/saat çakışma kontrolleri için Composite Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KursGruplari_Saha_Gun_Saat' AND object_id = OBJECT_ID(N'dbo.KursGruplari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_KursGruplari_Saha_Gun_Saat
    ON dbo.KursGruplari (SahaID, Gun, BaslangicSaati, BitisSaati)
    INCLUDE (BransID, EgitmenID, YasGrupID, Kontenjan);
END;
GO

-- 7. SistemLoglari: En güncel logların işlem türüne göre hızlı listelenmesi için Index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SistemLoglari_Tarih_Tur' AND object_id = OBJECT_ID(N'dbo.SistemLoglari'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_SistemLoglari_Tarih_Tur
    ON dbo.SistemLoglari (IslemTarihi DESC, IslemTuru);
END;
GO
