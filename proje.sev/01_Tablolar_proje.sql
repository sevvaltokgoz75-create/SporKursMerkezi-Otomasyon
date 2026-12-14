CREATE DATABASE SporKursMerkeziDB;
GO

USE SporKursMerkeziDB;
GO

CREATE TABLE Branslar (
    BransID INT IDENTITY(1,1) PRIMARY KEY,
    BransAdi NVARCHAR(50) NOT NULL UNIQUE,
    KiralanabilirMi BIT NOT NULL DEFAULT 0,
    SaatlikKiraUcreti DECIMAL(10,2) NULL,
    AylikKursUcreti DECIMAL(10,2) NOT NULL
);

CREATE TABLE Sahalar (
    SahaID INT IDENTITY(1,1) PRIMARY KEY,
    BransID INT NOT NULL FOREIGN KEY REFERENCES Branslar(BransID),
    SahaAdi NVARCHAR(60) NOT NULL UNIQUE,
    Kapasite INT NOT NULL CHECK (Kapasite > 0),
    AktifMi BIT NOT NULL DEFAULT 1
);

CREATE TABLE YasGruplari (
    YasGrupID INT IDENTITY(1,1) PRIMARY KEY,
    GrupAdi NVARCHAR(40) NOT NULL UNIQUE,
    MinYas INT NOT NULL,
    MaxYas INT NOT NULL,
    CONSTRAINT CK_YasAraligi CHECK (MaxYas >= MinYas)
);

CREATE TABLE Egitmenler (
    EgitmenID INT IDENTITY(1,1) PRIMARY KEY,
    AdSoyad NVARCHAR(80) NOT NULL,
    BransID INT NOT NULL FOREIGN KEY REFERENCES Branslar(BransID),
    Telefon NVARCHAR(15) NULL
);

CREATE TABLE Uyeler (
    UyeID INT IDENTITY(1,1) PRIMARY KEY,
    AdSoyad NVARCHAR(80) NOT NULL,
    DogumTarihi DATE NOT NULL,
    Telefon NVARCHAR(15) NOT NULL,
    KayitTarihi DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    AktifMi BIT NOT NULL DEFAULT 1
);

CREATE TABLE KursGruplari (
    KursGrupID INT IDENTITY(1,1) PRIMARY KEY,
    BransID INT NOT NULL FOREIGN KEY REFERENCES Branslar(BransID),
    SahaID INT NOT NULL FOREIGN KEY REFERENCES Sahalar(SahaID),
    YasGrupID INT NOT NULL FOREIGN KEY REFERENCES YasGruplari(YasGrupID),
    EgitmenID INT NOT NULL FOREIGN KEY REFERENCES Egitmenler(EgitmenID),
    Gun NVARCHAR(20) NOT NULL,
    BaslangicSaati TIME NOT NULL,
    BitisSaati TIME NOT NULL,
    Kontenjan INT NOT NULL CHECK (Kontenjan > 0),
    CONSTRAINT CK_KursSaat CHECK (BitisSaati > BaslangicSaati)
);

CREATE TABLE KursKayitlari (
    KayitID INT IDENTITY(1,1) PRIMARY KEY,
    KursGrupID INT NOT NULL FOREIGN KEY REFERENCES KursGruplari(KursGrupID),
    UyeID INT NOT NULL FOREIGN KEY REFERENCES Uyeler(UyeID),
    KayitTarihi DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    KalanDersHakki INT NOT NULL DEFAULT 8,
    Durum NVARCHAR(20) NOT NULL DEFAULT N'Aktif',
    CONSTRAINT UQ_AyniKursaTekKayit UNIQUE (KursGrupID, UyeID)
);

CREATE TABLE SahaKiralamalari (
    KiralamaID INT IDENTITY(1,1) PRIMARY KEY,
    SahaID INT NOT NULL FOREIGN KEY REFERENCES Sahalar(SahaID),
    UyeID INT NOT NULL FOREIGN KEY REFERENCES Uyeler(UyeID),
    KiralamaTarihi DATE NOT NULL,
    BaslangicSaati TIME NOT NULL,
    BitisSaati TIME NOT NULL,
    ToplamUcret DECIMAL(10,2) NULL,
    Durum NVARCHAR(20) NOT NULL DEFAULT N'Onaylandı',
    CONSTRAINT CK_KiraSaat CHECK (BitisSaati > BaslangicSaati)
);

CREATE TABLE SistemLoglari (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    IslemTuru NVARCHAR(50) NOT NULL,
    Aciklama NVARCHAR(250) NOT NULL,
    IslemTarihi DATETIME NOT NULL DEFAULT GETDATE()
);
GO