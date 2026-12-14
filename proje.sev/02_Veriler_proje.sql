USE SporKursMerkeziDB;
GO

INSERT INTO Branslar (BransAdi, KiralanabilirMi, SaatlikKiraUcreti, AylikKursUcreti) VALUES
(N'Yüzme', 0, NULL, 1800.00),
(N'Tenis', 1, 450.00, 2200.00),
(N'Voleybol', 1, 800.00, 1600.00),
(N'Okçuluk', 0, NULL, 1500.00),
(N'Tekvando', 0, NULL, 1400.00),
(N'Pilates', 0, NULL, 1700.00),
(N'Jimnastik', 0, NULL, 1650.00);

INSERT INTO Sahalar (BransID, SahaAdi, Kapasite) VALUES
(1, N'Kapalı Yüzme Havuzu', 12),
(2, N'Tenis Kortu 1', 4),
(2, N'Tenis Kortu 2', 4),
(3, N'Kapalı Voleybol Sahası', 14),
(4, N'Okçuluk Poligonu', 8),
(5, N'Tekvando Tatami Salonu', 16),
(6, N'Pilates Stüdyosu', 10),
(7, N'Jimnastik Salonu', 12);

INSERT INTO YasGruplari (GrupAdi, MinYas, MaxYas) VALUES
(N'Çocuk Grubu', 6, 11),
(N'Genç Grubu', 12, 17),
(N'Yetişkin Grubu', 18, 65);

INSERT INTO Egitmenler (AdSoyad, BransID, Telefon) VALUES
(N'Ahmet Yılmaz', 1, '05551112201'),
(N'Selin Kaya', 2, '05551112202'),
(N'Burak Demir', 3, '05551112203'),
(N'Ece Aydın', 4, '05551112204'),
(N'Kaan Yıldız', 5, '05551112205'),
(N'Elif Şahin', 6, '05551112206'),
(N'Mert Arslan', 7, '05551112207'),
(N'Zeynep Korkmaz', 1, '05551112208');

INSERT INTO Uyeler (AdSoyad, DogumTarihi, Telefon) VALUES
(N'Şevval Tokgöz', '2006-06-22', '05321000001'),
(N'Büşra Yavuz', '2005-04-14', '05321000002'),
(N'İrem Boyacı', '2004-09-18', '05321000003'),
(N'Sena Alkan', '2005-11-30', '05321000004'),
(N'Yusuf Kaya', '2003-02-10', '05321000005'),

(N'Zeynep Aydın', '2017-05-10', '05321000006'),
(N'Eymen Yılmaz', '2018-03-21', '05321000007'),
(N'Elif Naz Demir', '2016-11-04', '05321000008'),
(N'Miraç Arslan', '2019-01-15', '05321000009'),
(N'Defne Öztürk', '2015-08-29', '05321000010'),
(N'Ömer Asaf Çelik', '2017-12-12', '05321000011'),
(N'Asel Şahin', '2018-07-03', '05321000012'),
(N'Kerem Efe Yıldız', '2016-02-19', '05321000013'),
(N'Azra Koç', '2019-06-25', '05321000014'),
(N'Poyraz Kurt', '2015-10-08', '05321000015'),
(N'Nehir Aksoy', '2017-04-17', '05321000016'),
(N'Çınar Polat', '2018-09-11', '05321000017'),
(N'Masal Erdoğan', '2016-06-30', '05321000018'),
(N'Alparslan Güneş', '2020-02-14', '05321000019'),
(N'İpek Karaca', '2015-12-01', '05321000020'),

(N'Kerem Can', '2011-08-20', '05321000021'),
(N'Ece Su Korkmaz', '2010-03-14', '05321000022'),
(N'Emirhan Doğan', '2012-07-22', '05321000023'),
(N'Yağmur Özkan', '2009-11-09', '05321000024'),
(N'Arda Bulut', '2013-05-18', '05321000025'),
(N'Sude Naz Tekin', '2011-01-27', '05321000026'),
(N'Kaan Yüksel', '2014-04-06', '05321000027'),
(N'Melisa Acar', '2010-09-15', '05321000028'),
(N'Batuhan Keskin', '2012-12-03', '05321000029'),
(N'Ceren Turan', '2009-06-11', '05321000030'),
(N'Tuna Uçar', '2013-08-24', '05321000031'),
(N'Duru Başaran', '2011-10-19', '05321000032'),
(N'Mert Efe Sönmez', '2014-02-28', '05321000033'),
(N'Nisa Nur Kılıç', '2010-05-07', '05321000034'),
(N'Berke Altun', '2012-03-31', '05321000035'),

(N'Deniz Koç', '2001-03-15', '05321000036'),
(N'Oğuzhan Erdem', '1998-07-12', '05321000037'),
(N'Gamze Taş', '2002-11-23', '05321000038'),
(N'Burak Can Yücel', '1995-04-09', '05321000039'),
(N'Merve Nur Akın', '2000-08-16', '05321000040'),
(N'Furkan Özdemir', '1999-01-29', '05321000041'),
(N'Buse Karahan', '2004-05-04', '05321000042'),
(N'Emre Kaplan', '1992-10-17', '05321000043'),
(N'Gizem Yalçın', '1997-06-21', '05321000044'),
(N'Tolga Dinç', '1994-12-08', '05321000045'),
(N'Hilal Çetin', '2001-09-02', '05321000046'),
(N'Serkan Avcı', '1989-03-26', '05321000047'),
(N'Tuğçe Bayraktar', '2003-07-14', '05321000048'),
(N'Hakan Güler', '1996-11-19', '05321000049'),
(N'Aslıhan Demirci', '2005-02-05', '05321000050');

INSERT INTO KursGruplari (BransID, SahaID, YasGrupID, EgitmenID, Gun, BaslangicSaati, BitisSaati, Kontenjan) VALUES
(1, 1, 1, 1, N'Cumartesi', '09:30', '10:30', 12),
(7, 8, 1, 7, N'Cumartesi', '11:00', '12:00', 10),
(5, 5, 1, 4, N'Pazar',     '10:00', '11:00', 8),
(5, 6, 1, 5, N'Pazar',     '11:30', '12:30', 14),

(2, 2, 2, 2, N'Cumartesi', '13:00', '14:30', 4),
(3, 4, 2, 3, N'Cumartesi', '15:00', '16:30', 14),
(1, 1, 2, 8, N'Pazar',     '13:00', '14:00', 12),
(5, 5, 2, 4, N'Pazar',     '14:30', '15:30', 8),

(6, 7, 3, 6, N'Pazartesi', '18:00', '19:00', 10),
(2, 3, 3, 2, N'Çarşamba',  '19:00', '20:30', 4),
(3, 4, 3, 3, N'Perşembe',  '19:30', '21:00', 14),
(1, 1, 3, 1, N'Cuma',      '18:30', '19:30', 12);
GO