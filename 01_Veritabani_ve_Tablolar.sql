/* ============================================================================
   PROJE   : SporKursMerkeziDB - Spor Kurs Merkezi Otomasyonu
   DOSYA   : 01_Veritabani_ve_Tablolar.sql
   AÇIKLAMA: Veritabanı ve birbirine FK ile bağlı 11 tablonun şema tanımı.
   NOT     : Eğer sunucunuzda eski SporKursMerkeziDB varsa ve sıfırdan kurulum
             yapmak istiyorsanız aşağıdaki DROP bloğunun yorumunu kaldırabilirsiniz.
   ============================================================================ */

/*
USE master;
GO
IF DB_ID(N'SporKursMerkeziDB') IS NOT NULL
BEGIN
    ALTER DATABASE SporKursMerkeziDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SporKursMerkeziDB;
END;
GO
*/

IF DB_ID(N'SporKursMerkeziDB') IS NULL
BEGIN
    CREATE DATABASE SporKursMerkeziDB;
END;
GO

USE SporKursMerkeziDB;
GO

-- 1. Branşlar (7 Spor Branşı)
CREATE TABLE dbo.Branslar (
    BransID           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Branslar PRIMARY KEY,
    BransAdi          NVARCHAR(50)      NOT NULL CONSTRAINT UQ_Branslar_BransAdi UNIQUE,
    KiralanabilirMi   BIT               NOT NULL CONSTRAINT DF_Branslar_KiralanabilirMi DEFAULT (0),
    SaatlikKiraUcreti DECIMAL(10,2)     NULL,
    AylikKursUcreti   DECIMAL(10,2)     NOT NULL,
    CONSTRAINT CK_Branslar_AylikKursUcreti CHECK (AylikKursUcreti > 0),
    CONSTRAINT CK_Branslar_KiraUcreti CHECK (
        (KiralanabilirMi = 0 AND SaatlikKiraUcreti IS NULL)
        OR (KiralanabilirMi = 1 AND SaatlikKiraUcreti > 0)
    )
);
GO

-- 2. Sahalar (Branşlara Bağlı Tesis/Salon/Kortlar)
CREATE TABLE dbo.Sahalar (
    SahaID   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Sahalar PRIMARY KEY,
    BransID  INT               NOT NULL CONSTRAINT FK_Sahalar_Branslar FOREIGN KEY REFERENCES dbo.Branslar(BransID),
    SahaAdi  NVARCHAR(60)      NOT NULL CONSTRAINT UQ_Sahalar_SahaAdi UNIQUE,
    Kapasite INT               NOT NULL CONSTRAINT CK_Sahalar_Kapasite CHECK (Kapasite > 0),
    AktifMi  BIT               NOT NULL CONSTRAINT DF_Sahalar_AktifMi DEFAULT (1)
);
GO

-- 3. Yaş Grupları
CREATE TABLE dbo.YasGruplari (
    YasGrupID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_YasGruplari PRIMARY KEY,
    GrupAdi   NVARCHAR(40)      NOT NULL CONSTRAINT UQ_YasGruplari_GrupAdi UNIQUE,
    MinYas    INT               NOT NULL CONSTRAINT CK_YasGruplari_MinYas CHECK (MinYas >= 0),
    MaxYas    INT               NOT NULL,
    CONSTRAINT CK_YasGruplari_YasAraligi CHECK (MaxYas >= MinYas)
);
GO

-- 4. Eğitmenler
CREATE TABLE dbo.Egitmenler (
    EgitmenID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Egitmenler PRIMARY KEY,
    AdSoyad   NVARCHAR(80)      NOT NULL,
    BransID   INT               NOT NULL CONSTRAINT FK_Egitmenler_Branslar FOREIGN KEY REFERENCES dbo.Branslar(BransID),
    Telefon   NVARCHAR(15)      NULL
);
GO

-- 5. Üyeler (Soft Delete: AktifMi = 1 aktif, 0 pasif)
CREATE TABLE dbo.Uyeler (
    UyeID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Uyeler PRIMARY KEY,
    AdSoyad     NVARCHAR(80)      NOT NULL,
    DogumTarihi DATE              NOT NULL,
    Telefon     NVARCHAR(15)      NOT NULL,
    KayitTarihi DATE              NOT NULL CONSTRAINT DF_Uyeler_KayitTarihi DEFAULT (CAST(GETDATE() AS DATE)),
    AktifMi     BIT               NOT NULL CONSTRAINT DF_Uyeler_AktifMi DEFAULT (1)
);
GO

-- 6. Kurs Grupları
CREATE TABLE dbo.KursGruplari (
    KursGrupID     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_KursGruplari PRIMARY KEY,
    BransID        INT               NOT NULL CONSTRAINT FK_KursGruplari_Branslar    FOREIGN KEY REFERENCES dbo.Branslar(BransID),
    SahaID         INT               NOT NULL CONSTRAINT FK_KursGruplari_Sahalar     FOREIGN KEY REFERENCES dbo.Sahalar(SahaID),
    YasGrupID      INT               NOT NULL CONSTRAINT FK_KursGruplari_YasGruplari FOREIGN KEY REFERENCES dbo.YasGruplari(YasGrupID),
    EgitmenID      INT               NOT NULL CONSTRAINT FK_KursGruplari_Egitmenler  FOREIGN KEY REFERENCES dbo.Egitmenler(EgitmenID),
    Gun            NVARCHAR(20)      NOT NULL CONSTRAINT CK_KursGruplari_Gun CHECK (
        Gun IN (N'Pazartesi', N'Salı', N'Çarşamba', N'Perşembe', N'Cuma', N'Cumartesi', N'Pazar')
    ),
    BaslangicSaati TIME              NOT NULL,
    BitisSaati     TIME              NOT NULL,
    Kontenjan      INT               NOT NULL CONSTRAINT CK_KursGruplari_Kontenjan CHECK (Kontenjan > 0),
    CONSTRAINT CK_KursGruplari_Saat CHECK (BitisSaati > BaslangicSaati)
);
GO

-- 7. Kurs Kayıtları
CREATE TABLE dbo.KursKayitlari (
    KayitID        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_KursKayitlari PRIMARY KEY,
    KursGrupID     INT               NOT NULL CONSTRAINT FK_KursKayitlari_KursGruplari FOREIGN KEY REFERENCES dbo.KursGruplari(KursGrupID),
    UyeID          INT               NOT NULL CONSTRAINT FK_KursKayitlari_Uyeler       FOREIGN KEY REFERENCES dbo.Uyeler(UyeID),
    KayitTarihi    DATE              NOT NULL CONSTRAINT DF_KursKayitlari_KayitTarihi    DEFAULT (CAST(GETDATE() AS DATE)),
    KalanDersHakki INT               NOT NULL CONSTRAINT DF_KursKayitlari_KalanDersHakki DEFAULT (8)
                                              CONSTRAINT CK_KursKayitlari_KalanDersHakki CHECK (KalanDersHakki >= 0),
    Durum          NVARCHAR(20)      NOT NULL CONSTRAINT DF_KursKayitlari_Durum DEFAULT (N'Aktif')
                                              CONSTRAINT CK_KursKayitlari_Durum CHECK (Durum IN (N'Aktif', N'Tamamlandı', N'İptal')),
    CONSTRAINT UQ_KursKayitlari_AyniKursaTekKayit UNIQUE (KursGrupID, UyeID)
);
GO

-- 8. Saha Kiralamaları
CREATE TABLE dbo.SahaKiralamalari (
    KiralamaID     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SahaKiralamalari PRIMARY KEY,
    SahaID         INT               NOT NULL CONSTRAINT FK_SahaKiralamalari_Sahalar FOREIGN KEY REFERENCES dbo.Sahalar(SahaID),
    UyeID          INT               NOT NULL CONSTRAINT FK_SahaKiralamalari_Uyeler  FOREIGN KEY REFERENCES dbo.Uyeler(UyeID),
    KiralamaTarihi DATE              NOT NULL,
    BaslangicSaati TIME              NOT NULL,
    BitisSaati     TIME              NOT NULL,
    ToplamUcret    DECIMAL(10,2)     NULL     CONSTRAINT CK_SahaKiralamalari_ToplamUcret CHECK (ToplamUcret IS NULL OR ToplamUcret >= 0),
    Durum          NVARCHAR(20)      NOT NULL CONSTRAINT DF_SahaKiralamalari_Durum DEFAULT (N'Onaylandı')
                                              CONSTRAINT CK_SahaKiralamalari_Durum CHECK (Durum IN (N'Onaylandı', N'Tamamlandı', N'İptal')),
    CONSTRAINT CK_SahaKiralamalari_Saat CHECK (BitisSaati > BaslangicSaati)
);
GO

-- 9. Branş Fiyat Değişim Logları (Branslar tablosuna FK ile bağlı)
CREATE TABLE dbo.BransFiyatLoglari (
    LogID           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BransFiyatLoglari PRIMARY KEY,
    BransID         INT               NOT NULL CONSTRAINT FK_BransFiyatLoglari_Branslar FOREIGN KEY REFERENCES dbo.Branslar(BransID),
    EskiAylikUcret  DECIMAL(10,2)     NULL,
    YeniAylikUcret  DECIMAL(10,2)     NULL,
    DegisimTarihi   DATETIME2         NOT NULL CONSTRAINT DF_BransFiyatLoglari_DegisimTarihi DEFAULT (SYSDATETIME())
);
GO

-- 10. Üye Silme (Pasife Alma) Logları (Çözüm A: Soft Delete + Uyeler tablosuna FK ile bağlı)
CREATE TABLE dbo.UyeSilmeLoglari (
    LogID          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_UyeSilmeLoglari PRIMARY KEY,
    UyeID          INT               NOT NULL CONSTRAINT FK_UyeSilmeLoglari_Uyeler FOREIGN KEY REFERENCES dbo.Uyeler(UyeID),
    SilinenAdSoyad NVARCHAR(100)     NOT NULL,
    SilmeTarihi    DATETIME2         NOT NULL CONSTRAINT DF_UyeSilmeLoglari_SilmeTarihi DEFAULT (SYSDATETIME())
);
GO

-- 11. Sistem Logları (Nullable FK'ler ile ilişkisel bütünlük korunur; Error 1785 riski için NO ACTION)
CREATE TABLE dbo.SistemLoglari (
    LogID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SistemLoglari PRIMARY KEY,
    IslemTuru   NVARCHAR(50)      NOT NULL,
    Aciklama    NVARCHAR(250)     NOT NULL,
    UyeID       INT               NULL CONSTRAINT FK_SistemLoglari_Uyeler           FOREIGN KEY REFERENCES dbo.Uyeler(UyeID)           ON DELETE NO ACTION,
    KursGrupID  INT               NULL CONSTRAINT FK_SistemLoglari_KursGruplari     FOREIGN KEY REFERENCES dbo.KursGruplari(KursGrupID) ON DELETE NO ACTION,
    KiralamaID  INT               NULL CONSTRAINT FK_SistemLoglari_SahaKiralamalari FOREIGN KEY REFERENCES dbo.SahaKiralamalari(KiralamaID) ON DELETE NO ACTION,
    BransID     INT               NULL CONSTRAINT FK_SistemLoglari_Branslar         FOREIGN KEY REFERENCES dbo.Branslar(BransID)       ON DELETE NO ACTION,
    IslemTarihi DATETIME2         NOT NULL CONSTRAINT DF_SistemLoglari_IslemTarihi DEFAULT (SYSDATETIME())
);
GO
