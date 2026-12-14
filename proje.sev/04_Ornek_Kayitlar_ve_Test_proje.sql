USE SporKursMerkeziDB;
GO

INSERT INTO KursKayitlari (KursGrupID, UyeID, KalanDersHakki) VALUES
-- Yetişkin Grubu Kayıtları (UyeID 1 zaten Grup 9'da kayıtlı)
(9, 2, 8),   -- Büşra Yavuz -> Yetişkin Pilates
(9, 3, 8),   -- İrem Boyacı -> Yetişkin Pilates
(10, 4, 8),  -- Sena Alkan -> Yetişkin Tenis
(10, 5, 8),  -- Yusuf Kaya -> Yetişkin Tenis
(11, 36, 8), -- Deniz Koç -> Yetişkin Voleybol
(11, 37, 8), -- Oğuzhan Erdem -> Yetişkin Voleybol
(12, 38, 8), -- Gamze Taş -> Yetişkin Yüzme
(12, 39, 8), -- Burak Can Yücel -> Yetişkin Yüzme

-- Çocuk Grubu Kayıtları (UyeID 6-20 arası)
(1, 6, 8),   -- Zeynep Aydın -> Çocuk Yüzme
(1, 7, 8),   -- Eymen Yılmaz -> Çocuk Yüzme
(2, 8, 8),   -- Elif Naz Demir -> Çocuk Jimnastik
(2, 9, 8),   -- Miraç Arslan -> Çocuk Jimnastik
(3, 10, 8),  -- Defne Öztürk -> Çocuk Okçuluk
(4, 11, 8),  -- Ömer Asaf Çelik -> Çocuk Tekvando

-- Genç Grubu Kayıtları (UyeID 21-35 arası)
(5, 21, 8),  -- Kerem Can -> Genç Tenis
(5, 22, 8),  -- Ece Su Korkmaz -> Genç Tenis
(6, 23, 8),  -- Emirhan Doğan -> Genç Voleybol
(6, 24, 8),  -- Yağmur Özkan -> Genç Voleybol
(7, 25, 8),  -- Arda Bulut -> Genç Yüzme
(8, 26, 8);  -- Sude Naz Tekin -> Genç Okçuluk
GO

SELECT * FROM vw_UyeDersDetaylari;