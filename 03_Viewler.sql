/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 03_Viewler.sql
   AÇIKLAMA: Üye-ders detay view'ı, mevcut 4 istatistik view'ı (iyileştirilmiş)
             ve VTYS özel sorgular gereksinimine uygun 7 ek analitik view.
   ============================================================================ */

USE SporKursMerkeziDB;
GO

-- 1. Üye-Ders Detayları (Mevcut view, KayitID/UyeAktifMi/BransID ile zenginleştirildi)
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

-- 2. En Çok Kayıt Yapılan Branş (Mevcut istatistik view'ı - ID bazlı gruplama)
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

-- 3. En Az Kayıt Yapılan Branş (Mevcut istatistik view'ı - ID bazlı gruplama)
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

-- 4. En Çok Dersi (Grubu) Olan Eğitmen (Mevcut istatistik view'ı)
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

-- 5. En Az Dersi (Grubu) Olan Eğitmen (Mevcut istatistik view'ı)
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

-- 6. Özel Sorgu: En Yüksek Ücretli Branş ("En pahalı ürün" örneğinin karşılığı)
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

-- 7. Özel Sorgu: En Çok Kurs Kaydı Yapan Aktif Üyeler ("En çok ürün alan müşteri" karşılığı)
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

-- 8. Özel Sorgu: En Yüksek Toplam Ödeme Yapan Üyeler (Kurs + Saha Kiralama Ciro Liderleri)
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

-- 9. Özel Sorgu: Branş Bazlı Gelir ve Kontenjan Doluluk Analizi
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

-- 10. Özel Sorgu: En Yoğun Sahalar (Planlı Kurs + Onaylı/Tamamlanan Kiralama)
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

-- 11. Özel Sorgu: Eğitmen Performans Özeti (Grup Sayısı ve Aktif Öğrenci Sayısı)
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

-- 12. Özel Sorgu: Ders Hakkı Bitmek Üzere Olan Aktif Üyeler (KalanDersHakki <= 2)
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
