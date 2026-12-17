USE SporKursMerkeziDB;
GO

DECLARE @OkculukBransID INT = (SELECT TOP 1 BransID FROM Branslar WHERE BransAdi LIKE '%Okçuluk%');
DECLARE @SahaID INT = COALESCE(
    (SELECT TOP 1 SahaID FROM Sahalar WHERE BransID = @OkculukBransID),
    (SELECT TOP 1 SahaID FROM Sahalar)
);
DECLARE @EgitmenID INT = COALESCE(
    (SELECT TOP 1 EgitmenID FROM Egitmenler WHERE BransID = @OkculukBransID),
    (SELECT TOP 1 EgitmenID FROM Egitmenler)
);
DECLARE @YasGrupID INT = (SELECT TOP 1 YasGrupID FROM YasGruplari);

-- 1. Okçuluk için yeni kurs grubu oluştur
INSERT INTO KursGruplari (BransID, SahaID, YasGrupID, EgitmenID, Gun, BaslangicSaati, BitisSaati)
VALUES (@OkculukBransID, @SahaID, @YasGrupID, @EgitmenID, 'Cumartesi', '14:00', '15:30');

DECLARE @YeniGrupID INT = SCOPE_IDENTITY();

-- 2. Mevcut kayıtlardan rastgele 4 kişiyi Okçuluk grubuna aktar
UPDATE TOP (4) KursKayitlari
SET KursGrupID = @YeniGrupID
WHERE KursGrupID <> @YeniGrupID;
GO

-- 3. Sonuçları kontrol et
SELECT * FROM vw_EnCokKayitliBrans;
SELECT * FROM vw_EnAzKayitliBrans;