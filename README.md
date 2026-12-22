# StayFit — Spor Kurs Merkezi Otomasyonu

![SQL Server](https://img.shields.io/badge/SQL%20Server-SSMS-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![C#](https://img.shields.io/badge/C%23-Windows%20Forms-512BD4?style=for-the-badge&logo=dotnet&logoColor=white)
![.NET](https://img.shields.io/badge/.NET-10.0-5C2D91?style=for-the-badge)

**StayFit**, bir spor kurs merkezinin günlük tüm işlerini tek yerden yönetmek için geliştirilmiş masaüstü otomasyon uygulaması ve ilişkisel veritabanı projesidir.

Proje **7 spor branşını** kapsar: **Yüzme, Tenis, Voleybol, Okçuluk, Tekvando, Pilates ve Jimnastik.**

---

## Neler Yapılabilir?

- **Üye Yönetimi:** Yeni üye ekleme, bilgi güncelleme, ad/telefon ile hızlı arama, üyeyi pasife alma (veri kaybı olmadan) ve gerekirse yeniden aktif etme.
- **Branş, Saha, Yaş Grubu ve Eğitmen Yönetimi:** Kurs ücretleri, saatlik saha kira tarifeleri, salon kapasiteleri ve eğitmen bilgileri tek ekrandan yönetilir.
- **Kurs Grubu ve Program Takibi:** Hangi branşın hangi gün, saat, saha ve eğitmenle açıldığı ile kontenjan doluluk durumu anlık izlenir.
- **Kurs Kaydı ve Yoklama:** Üye kaydı yapılırken yaş aralığı ve kontenjan otomatik kontrol edilir; derse katılan üyenin kalan ders hakkı tek tuşla düşürülür.
- **Saha Kiralama (Tenis & Voleybol):** Saat seçildiğinde ücret otomatik hesaplanır; aynı saatte başka kiralama veya planlı kurs dersi varsa sistem çakışmayı engeller.
- **Hazır Raporlar ve Grafikler:** En çok kayıt yapılan branş, en yüksek ücretli branş, en çok harcama yapan üyeler, branş gelirleri ve saha yoğunluğu gibi 9 farklı rapor tablo ve grafik olarak görüntülenebilir, CSV olarak dışa aktarılabilir.
- **Otomatik Kayıt Geçmişi (Loglar):** Yapılan tüm kayıtlar, branş fiyat değişiklikleri ve pasife alınan üyeler otomatik olarak kayıt altına alınır.

---

## Kullanılan Teknolojiler

| Bölüm | Teknoloji |
| :--- | :--- |
| **Veritabanı** | Microsoft SQL Server (SSMS) |
| **Masaüstü Uygulama** | C# Windows Forms (.NET 10.0) |
| **Veritabanı İletişimi** | `Microsoft.Data.SqlClient` (Tüm işlemler Stored Procedure ile yapılır) |
| **Kod Yapısı** | Katmanlı OOP Mimarisi (`Models`, `DataAccess`, `Services`, `UI`) |

---

## Veritabanı Yapısı (11 İlişkili Tablo)

Veritabanında yer alan **11 tablonun tamamı** birbiriyle yabancı anahtar (Foreign Key) ile ilişkilidir:

- **Temel Tanım Tabloları:** `Branslar`, `Sahalar`, `YasGruplari`, `Egitmenler`, `Uyeler`
- **İşlem Tabloları:** `KursGruplari`, `KursKayitlari`, `SahaKiralamalari`
- **Otomatik Geçmiş (Log) Tabloları:** `SistemLoglari`, `BransFiyatLoglari`, `UyeSilmeLoglari`

### Veritabanı İlişki Diyagramı (SSMS)

![SporKursMerkeziDB ER Diyagramı](ER_diyagram%C4%B1.png)

### İlişki Özeti (Mermaid Diyagramı)

```mermaid
erDiagram
    Branslar ||--o{ Sahalar : "sahip"
    Branslar ||--o{ Egitmenler : "uzmanlik"
    Branslar ||--o{ KursGruplari : "acilir"
    Branslar ||--o{ BransFiyatLoglari : "fiyat gecmisi"
    Branslar ||--o{ SistemLoglari : "islem logu"

    Sahalar ||--o{ KursGruplari : "ders yapilir"
    Sahalar ||--o{ SahaKiralamalari : "kiralanir"
    YasGruplari ||--o{ KursGruplari : "yas araligi"
    Egitmenler ||--o{ KursGruplari : "ders verir"

    KursGruplari ||--o{ KursKayitlari : "kayit alir"
    KursGruplari ||--o{ SistemLoglari : "islem logu"

    Uyeler ||--o{ KursKayitlari : "kursa katilir"
    Uyeler ||--o{ SahaKiralamalari : "saha kiralar"
    Uyeler ||--o{ UyeSilmeLoglari : "pasife alma logu"
    Uyeler ||--o{ SistemLoglari : "islem logu"

    SahaKiralamalari ||--o{ SistemLoglari : "islem logu"
```

---

## Klasör Yapısı

```text
proje.sev/
├── README.md                                            # Proje tanıtım ve kurulum rehberi
├── ER_diyagramı.png                                     # SSMS veritabanı ilişki diyagramı
├── Database/                                            # SQL Server kurulum ve güncelleme dosyaları
│   ├── 01_Veritabani_ve_Tablolar.sql                    # Veritabanı ve 11 tablo
│   ├── 02_Ornek_Veriler.sql                             # Başlangıç verileri (7 branş, 50 üye vb.)
│   ├── 03_Viewler.sql                                   # Hazır görünüm (View) sorguları
│   ├── 04_Stored_Procedureler.sql                       # Tüm ekleme/okuma/güncelleme/silme ve rapor prosedürleri
│   ├── 05_Triggerlar.sql                                # Yaş, kontenjan, çakışma ve log tetikleyicileri
│   ├── 06_Indexler.sql                                  # Arama ve raporları hızlandıran indeksler
│   ├── 07_Test_ve_Transaction_Senaryolari.sql           # Doğrulama ve transaction testleri
│   ├── 08_KursGruplari_Brans_Saha_Egitmen_Kontrol.sql   # Branş-saha-eğitmen tutarlılık kontrolü
│   └── 00_Mevcut_DB_Guncelleme.sql                      # Mevcut DB'yi veri silmeden güncelleyen script
└── SporKursMerkeziOtomasyon/                            # C# Windows Forms masaüstü uygulaması
    ├── SporKursMerkeziOtomasyon.slnx                    # Visual Studio çözüm dosyası
    ├── Assets/                                          # Logo, banner ve kart görselleri
    └── SporKursMerkeziOtomasyon/
        ├── Models/                                      # Veri modelleri (Uye, Brans, Saha vb.)
        ├── DataAccess/                                  # DbHelper ve Stored Procedure çağrıları
        ├── Services/                                    # İş kuralları ve hata yönetimi
        └── UI/                                          # StayFit tema ve ekran arayüzleri
```

---

## Adım Adım Kurulum

### Gereken Programlar
- **Microsoft SQL Server** (Express veya Developer) ve **SSMS**
- **Visual Studio** (.NET 10.0 Masaüstü Geliştirme desteği ile)

### 1. Adım: Veritabanını Kurun
SSMS uygulamasını açın ve `Database/` klasöründeki dosyaları sırayla çalıştırın (**F5**):

1. `01_Veritabani_ve_Tablolar.sql`
2. `02_Ornek_Veriler.sql`
3. `03_Viewler.sql`
4. `04_Stored_Procedureler.sql`
5. `05_Triggerlar.sql`
6. `06_Indexler.sql`
7. `08_KursGruplari_Brans_Saha_Egitmen_Kontrol.sql`
8. *(İsteğe bağlı)* `07_Test_ve_Transaction_Senaryolari.sql` ile kurulumu test edebilirsiniz.

> **Not:** Bilgisayarınızda eski bir `SporKursMerkeziDB` veritabanı zaten varsa, verilerinizi silmeden güncellemek için yalnızca `00_Mevcut_DB_Guncelleme.sql` ve `08_KursGruplari_Brans_Saha_Egitmen_Kontrol.sql` dosyalarını çalıştırmanız yeterlidir.

### 2. Adım: Veritabanı Bağlantısını Kontrol Edin
Uygulama varsayılan olarak yerel SQL Server (`localhost`) ile bağlanır. Farklı bir sunucu adı (örneğin `localhost\SQLEXPRESS`) kullanıyorsanız şu dosyadaki bağlantı adresini güncelleyin:

`SporKursMerkeziOtomasyon/SporKursMerkeziOtomasyon/DataAccess/DbHelper.cs`

```csharp
private static readonly string connectionString =
    "Server=localhost;Database=SporKursMerkeziDB;Trusted_Connection=True;TrustServerCertificate=True;";
```

### 3. Adım: Uygulamayı Çalıştırın
1. `SporKursMerkeziOtomasyon/SporKursMerkeziOtomasyon.slnx` dosyasını Visual Studio ile açın.
2. **F5** tuşuna basarak uygulamayı başlatın.
3. Alt durum çubuğunda **`Bağlantı Durumu: ✓ Bağlı`** yazısını gördüğünüzde sistem kullanıma hazırdır.

---

## Uygulamadaki Ekranlar

| Ekran | Ne İşe Yarar? |
| :--- | :--- |
| **Ana Sayfa** | Toplam üye, aktif kayıt, kiralama ve gelir kartları, Türkçe takvim, canlı grafik, uyarılar, son kayıtlar ve hızlı işlem kısayolları. |
| **Üyeler** | Üye ekleme, güncelleme, arama, pasife alma ve pasif üyeleri geri açma. |
| **Tanımlar** | 4 sekmede Branşlar (ücret yönetimi), Sahalar, Yaş Grupları ve Eğitmenler. |
| **Kurs Grupları** | Haftalık kurs programı oluşturma, branş/yaş filtreleme ve kontenjan takibi. |
| **Kurs Kayıtları** | Üyeyi kurs grubuna kaydetme ve tek tuşla **Ders Katılımı İşle (Hak Düşür)** işlemi. |
| **Saha Kiralamaları** | Kiralanabilir sahalarda tahmini ücret hesaplama, rezervasyon oluşturma ve iptal etme. |
| **Raporlar** | 9 hazır özel rapor, tarih/eşik filtreleri, karşılaştırmalı grafik ve CSV dışa aktarma. |
| **Sistem Logları** | Genel işlem geçmişi, branş fiyat değişim geçmişi ve pasife alınan üyeler. |

---

## Sistemdeki Otomatik Kontroller

Uygulama hatalı kayıtları veritabanı seviyesinde engelleyip kullanıcıya anlaşılır Türkçe uyarı verir:

- **Yaş Sınırı Kontrolü:** Üyenin yaşı seçilen grubun yaş aralığına uymuyorsa kayıt engellenir.
- **Kontenjan & Kapasite Kontrolü:** Kontenjanı dolan gruba yeni kayıt yapılamaz; saha kapasitesini aşan grup açılamaz.
- **Branş – Saha – Eğitmen Uyumu:** Bir kurs grubuna yalnızca o branşa ait aktif saha ve eğitmen atanabilir.
- **Saha Çakışma Engeli:** Aynı gün ve saatte başka kiralama veya planlı kurs dersi varsa kiralama reddedilir.
- **Otomatik Ücret ve Geçmiş Kaydı:** Saha kiralama ücreti süreye göre otomatik hesaplanır; branş fiyat değişimleri ve pasife alınan üyeler ayrı log tablolarında saklanır.
