/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 02_Ornek_Veriler.sql
   AÇIKLAMA: 7 branş, 8 saha, 3 yaş grubu, 8 eğitmen, 50 üye, 12 kurs grubu,
             26 örnek kurs kaydı, 12 örnek saha kiralaması ve başlangıç logları.
   DÜZELTME: Eski 02_Veriler_proje.sql dosyasındaki Okçuluk gruplarının (Grup 3 ve 8)
             BransID=5 hatası BransID=4 (Okçuluk) olarak düzeltilmiştir.
   ============================================================================ */

USE SporKursMerkeziDB;
GO

-- 1. Branşlar (7 Branş)
INSERT INTO dbo.Branslar (BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti) VALUES
(N'Yüzme',     0, NULL,   1800.00), -- BransID = 1
(N'Tenis',     1, 450.00, 2200.00), -- BransID = 2 (En yüksek aylık ücret)
(N'Voleybol',  1, 800.00, 1600.00), -- BransID = 3
(N'Okçuluk',   0, NULL,   1500.00), -- BransID = 4
(N'Tekvando',  0, NULL,   1400.00), -- BransID = 5 (En düşük aylık ücret)
(N'Pilates',   0, NULL,   1700.00), -- BransID = 6
(N'Jimnastik', 0, NULL,   1650.00); -- BransID = 7
GO

-- 2. Sahalar (8 Saha)
INSERT INTO dbo.Sahalar (BransID, SahaAdi, Kapasite) VALUES
(1, N'Kapalı Yüzme Havuzu',    12), -- SahaID = 1
(2, N'Tenis Kortu 1',           4), -- SahaID = 2 (Kiralanabilir)
(2, N'Tenis Kortu 2',           4), -- SahaID = 3 (Kiralanabilir)
(3, N'Kapalı Voleybol Sahası', 14), -- SahaID = 4 (Kiralanabilir)
(4, N'Okçuluk Poligonu',        8), -- SahaID = 5
(5, N'Tekvando Tatami Salonu', 16), -- SahaID = 6
(6, N'Pilates Stüdyosu',       10), -- SahaID = 7
(7, N'Jimnastik Salonu',       12); -- SahaID = 8
GO

-- 3. Yaş Grupları (3 Grup)
INSERT INTO dbo.YasGruplari (GrupAdi, MinYas, MaxYas) VALUES
(N'Çocuk Grubu',     6, 11), -- YasGrupID = 1
(N'Genç Grubu',     12, 17), -- YasGrupID = 2
(N'Yetişkin Grubu', 18, 65); -- YasGrupID = 3
GO

-- 4. Eğitmenler (8 Eğitmen)
INSERT INTO dbo.Egitmenler (AdSoyad, BransID, Telefon) VALUES
(N'Ahmet Yılmaz',   1, N'05551112201'), -- EgitmenID = 1 (Yüzme)
(N'Selin Kaya',     2, N'05551112202'), -- EgitmenID = 2 (Tenis)
(N'Burak Demir',    3, N'05551112203'), -- EgitmenID = 3 (Voleybol)
(N'Ece Aydın',      4, N'05551112204'), -- EgitmenID = 4 (Okçuluk)
(N'Kaan Yıldız',    5, N'05551112205'), -- EgitmenID = 5 (Tekvando)
(N'Elif Şahin',     6, N'05551112206'), -- EgitmenID = 6 (Pilates)
(N'Mert Arslan',    7, N'05551112207'), -- EgitmenID = 7 (Jimnastik)
(N'Zeynep Korkmaz', 1, N'05551112208'); -- EgitmenID = 8 (Yüzme)
GO

-- 5. Üyeler (50 Üye)
INSERT INTO dbo.Uyeler (AdSoyad, DogumTarihi, Telefon) VALUES
-- Yetişkin Üyeler (1-5)
(N'Şevval Tokgöz',   '2006-06-22', N'05321000001'),
(N'Büşra Yavuz',     '2005-04-14', N'05321000002'),
(N'İrem Boyacı',     '2004-09-18', N'05321000003'),
(N'Sena Alkan',      '2005-11-30', N'05321000004'),
(N'Yusuf Kaya',      '2003-02-10', N'05321000005'),

-- Çocuk Grubu Üyeleri (6-20)
(N'Zeynep Aydın',    '2017-05-10', N'05321000006'),
(N'Eymen Yılmaz',    '2018-03-21', N'05321000007'),
(N'Elif Naz Demir',  '2016-11-04', N'05321000008'),
(N'Miraç Arslan',    '2019-01-15', N'05321000009'),
(N'Defne Öztürk',    '2015-08-29', N'05321000010'),
(N'Ömer Asaf Çelik', '2017-12-12', N'05321000011'),
(N'Asel Şahin',      '2018-07-03', N'05321000012'),
(N'Kerem Efe Yıldız','2016-02-19', N'05321000013'),
(N'Azra Koç',        '2019-06-25', N'05321000014'),
(N'Poyraz Kurt',     '2015-10-08', N'05321000015'),
(N'Nehir Aksoy',     '2017-04-17', N'05321000016'),
(N'Çınar Polat',     '2018-09-11', N'05321000017'),
(N'Masal Erdoğan',   '2016-06-30', N'05321000018'),
(N'Alparslan Güneş', '2020-02-14', N'05321000019'),
(N'İpek Karaca',     '2015-12-01', N'05321000020'),

-- Genç Grubu Üyeleri (21-35)
(N'Kerem Can',       '2011-08-20', N'05321000021'),
(N'Ece Su Korkmaz',  '2010-03-14', N'05321000022'),
(N'Emirhan Doğan',   '2012-07-22', N'05321000023'),
(N'Yağmur Özkan',    '2009-11-09', N'05321000024'),
(N'Arda Bulut',      '2013-05-18', N'05321000025'),
(N'Sude Naz Tekin',  '2011-01-27', N'05321000026'),
(N'Kaan Yüksel',     '2014-04-06', N'05321000027'),
(N'Melisa Acar',     '2010-09-15', N'05321000028'),
(N'Batuhan Keskin',  '2012-12-03', N'05321000029'),
(N'Ceren Turan',     '2009-06-11', N'05321000030'),
(N'Tuna Uçar',       '2013-08-24', N'05321000031'),
(N'Duru Başaran',    '2011-10-19', N'05321000032'),
(N'Mert Efe Sönmez', '2014-02-28', N'05321000033'),
(N'Nisa Nur Kılıç',  '2010-05-07', N'05321000034'),
(N'Berke Altun',     '2012-03-31', N'05321000035'),

-- Yetişkin Grubu Üyeleri (36-50)
(N'Deniz Koç',       '2001-03-15', N'05321000036'),
(N'Oğuzhan Erdem',   '1998-07-12', N'05321000037'),
(N'Gamze Taş',       '2002-11-23', N'05321000038'),
(N'Burak Can Yücel', '1995-04-09', N'05321000039'),
(N'Merve Nur Akın',  '2000-08-16', N'05321000040'),
(N'Furkan Özdemir',  '1999-01-29', N'05321000041'),
(N'Buse Karahan',    '2004-05-04', N'05321000042'),
(N'Emre Kaplan',     '1992-10-17', N'05321000043'),
(N'Gizem Yalçın',    '1997-06-21', N'05321000044'),
(N'Tolga Dinç',      '1994-12-08', N'05321000045'),
(N'Hilal Çetin',     '2001-09-02', N'05321000046'),
(N'Serkan Avcı',     '1989-03-26', N'05321000047'),
(N'Tuğçe Bayraktar', '2003-07-14', N'05321000048'),
(N'Hakan Güler',     '1996-11-19', N'05321000049'),
(N'Aslıhan Demirci', '2005-02-05', N'05321000050');
GO

-- 6. Kurs Grupları (12 Grup - Tüm 7 branşı kapsar, çakışma yok, kontenjan <= kapasite)
INSERT INTO dbo.KursGruplari (BransID, SahaID, YasGrupID, EgitmenID, Gun, BaslangicSaati, BitisSaati, Kontenjan) VALUES
-- Çocuk Grupları (1-4)
(1, 1, 1, 1, N'Cumartesi', '09:30', '10:30', 12), -- KursGrupID = 1  (Çocuk Yüzme)
(7, 8, 1, 7, N'Cumartesi', '11:00', '12:00', 10), -- KursGrupID = 2  (Çocuk Jimnastik)
(4, 5, 1, 4, N'Pazar',     '10:00', '11:00',  8), -- KursGrupID = 3  (Çocuk Okçuluk - BransID=4 düzeltildi)
(5, 6, 1, 5, N'Pazar',     '11:30', '12:30', 14), -- KursGrupID = 4  (Çocuk Tekvando)

-- Genç Grupları (5-8)
(2, 2, 2, 2, N'Cumartesi', '13:00', '14:30',  4), -- KursGrupID = 5  (Genç Tenis)
(3, 4, 2, 3, N'Cumartesi', '15:00', '16:30', 14), -- KursGrupID = 6  (Genç Voleybol)
(1, 1, 2, 8, N'Pazar',     '13:00', '14:00', 12), -- KursGrupID = 7  (Genç Yüzme)
(4, 5, 2, 4, N'Pazar',     '14:30', '15:30',  8), -- KursGrupID = 8  (Genç Okçuluk - BransID=4 düzeltildi)

-- Yetişkin Grupları (9-12)
(6, 7, 3, 6, N'Pazartesi', '18:00', '19:00', 10), -- KursGrupID = 9  (Yetişkin Pilates)
(2, 3, 3, 2, N'Çarşamba',  '19:00', '20:30',  4), -- KursGrupID = 10 (Yetişkin Tenis)
(3, 4, 3, 3, N'Perşembe',  '19:30', '21:00', 14), -- KursGrupID = 11 (Yetişkin Voleybol)
(1, 1, 3, 1, N'Cuma',      '18:30', '19:30', 12); -- KursGrupID = 12 (Yetişkin Yüzme)
GO

-- 7. Örnek Kurs Kayıtları (26 Kayıt - Tüm yaş sınırlarına ve kontenjanlara uygun)
INSERT INTO dbo.KursKayitlari (KursGrupID, UyeID, KalanDersHakki, Durum) VALUES
-- Yetişkin Grubu Kayıtları
(9,  1, 8, N'Aktif'), -- Şevval Tokgöz -> Yetişkin Pilates
(10, 1, 2, N'Aktif'), -- Şevval Tokgöz -> Yetişkin Tenis (ders hakkı azalan örnek)
(12, 1, 6, N'Aktif'), -- Şevval Tokgöz -> Yetişkin Yüzme (çoklu kayıt lideri)
(9,  2, 8, N'Aktif'), -- Büşra Yavuz -> Yetişkin Pilates
(12, 2, 5, N'Aktif'), -- Büşra Yavuz -> Yetişkin Yüzme
(9,  3, 8, N'Aktif'), -- İrem Boyacı -> Yetişkin Pilates
(10, 4, 8, N'Aktif'), -- Sena Alkan -> Yetişkin Tenis
(10, 5, 1, N'Aktif'), -- Yusuf Kaya -> Yetişkin Tenis (ders hakkı azalan örnek)
(11, 36, 8, N'Aktif'),-- Deniz Koç -> Yetişkin Voleybol
(12, 36, 7, N'Aktif'),-- Deniz Koç -> Yetişkin Yüzme
(11, 37, 8, N'Aktif'),-- Oğuzhan Erdem -> Yetişkin Voleybol
(12, 38, 8, N'Aktif'),-- Gamze Taş -> Yetişkin Yüzme
(12, 39, 2, N'Aktif'),-- Burak Can Yücel -> Yetişkin Yüzme (ders hakkı azalan örnek)
(9,  40, 8, N'Aktif'),-- Merve Nur Akın -> Yetişkin Pilates

-- Çocuk Grubu Kayıtları
(1, 6,  8, N'Aktif'), -- Zeynep Aydın -> Çocuk Yüzme
(1, 7,  8, N'Aktif'), -- Eymen Yılmaz -> Çocuk Yüzme
(2, 8,  8, N'Aktif'), -- Elif Naz Demir -> Çocuk Jimnastik
(2, 9,  8, N'Aktif'), -- Miraç Arslan -> Çocuk Jimnastik
(3, 10, 8, N'Aktif'), -- Defne Öztürk -> Çocuk Okçuluk
(4, 11, 8, N'Aktif'), -- Ömer Asaf Çelik -> Çocuk Tekvando

-- Genç Grubu Kayıtları
(5, 21, 8, N'Aktif'), -- Kerem Can -> Genç Tenis
(5, 22, 8, N'Aktif'), -- Ece Su Korkmaz -> Genç Tenis
(6, 23, 8, N'Aktif'), -- Emirhan Doğan -> Genç Voleybol
(6, 24, 8, N'Aktif'), -- Yağmur Özkan -> Genç Voleybol
(7, 25, 8, N'Aktif'), -- Arda Bulut -> Genç Yüzme
(8, 26, 8, N'Aktif'); -- Sude Naz Tekin -> Genç Okçuluk
GO

-- 8. Örnek Saha Kiralamaları (12 Kiralama - Tenis Kortu 1/2 ve Kapalı Voleybol Sahası, kurs saatleriyle çakışmaz)
INSERT INTO dbo.SahaKiralamalari (SahaID, UyeID, KiralamaTarihi, BaslangicSaati, BitisSaati, ToplamUcret, Durum) VALUES
-- Ekim 2026
(2, 1,  '2026-10-12', '17:00', '18:30',  675.00, N'Tamamlandı'), -- Tenis Kortu 1 (1.5 saat)
(4, 36, '2026-10-16', '20:00', '22:00', 1600.00, N'Tamamlandı'), -- Voleybol (2 saat)
(3, 4,  '2026-10-20', '18:00', '19:00',  450.00, N'Tamamlandı'), -- Tenis Kortu 2 (1 saat)

-- Kasım 2026
(2, 1,  '2026-11-03', '18:00', '20:00',  900.00, N'Tamamlandı'), -- Tenis Kortu 1 (2 saat)
(4, 37, '2026-11-09', '19:00', '20:30', 1200.00, N'Tamamlandı'), -- Voleybol (1.5 saat)
(3, 5,  '2026-11-15', '11:00', '12:30',  675.00, N'Tamamlandı'), -- Tenis Kortu 2 (1.5 saat)
(4, 36, '2026-11-22', '16:00', '18:00', 1600.00, N'Tamamlandı'), -- Voleybol (2 saat)

-- Aralık 2026
(2, 1,  '2026-12-01', '19:00', '20:00',  450.00, N'Onaylandı'),  -- Tenis Kortu 1 (1 saat)
(3, 2,  '2026-12-04', '17:00', '18:30',  675.00, N'Onaylandı'),  -- Tenis Kortu 2 (1.5 saat)
(4, 38, '2026-12-08', '18:30', '20:00', 1200.00, N'Onaylandı'),  -- Voleybol (1.5 saat)
(2, 4,  '2026-12-13', '10:00', '11:30',  675.00, N'Onaylandı'),  -- Tenis Kortu 1 (1.5 saat)
(3, 39, '2026-12-16', '10:00', '11:00',  450.00, N'Onaylandı');  -- Tenis Kortu 2 (1 saat - Çarşamba sabah)
GO

-- 9. Başlangıç Sistem Logu
INSERT INTO dbo.SistemLoglari (IslemTuru, Aciklama, BransID)
VALUES (N'Sistem Kurulumu', N'SporKursMerkeziDB başlangıç verileri başarıyla yüklendi.', 1);
GO
