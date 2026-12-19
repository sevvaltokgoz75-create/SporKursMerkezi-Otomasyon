using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using SporKursMerkeziOtomasyon.UI;
using SporKursMerkeziOtomasyon.UI.Controls;

namespace SporKursMerkeziOtomasyon
{
    public partial class Form1 : Form
    {
        private readonly Dictionary<string, (string Baslik, string AltBaslik, UserControl Kontrol)> _moduller = new();
        private readonly List<SidebarNavButton> _navButtons = [];

        private GradientSidebarPanel _sidebar = null!;
        private StayFitBrandPanel _brandPanel = null!;
        private SidebarNavButton _btnCikis = null!;
        private Panel _icerikPanel = null!;
        private Panel _moduleHeaderBar = null!;
        private Label _lblTopBaslik = null!;
        private Label _lblTopAltBaslik = null!;
        private StatusFooterBar _footerBar = null!;
        private string _aktifModulKey = "Dashboard";

        public Form1()
        {
            InitializeComponent();
            SetStyle(ControlStyles.OptimizedDoubleBuffer | ControlStyles.AllPaintingInWmPaint, true);
            ArayuzuOlustur();
        }

        private void Form1_Load(object? sender, EventArgs e)
        {
            _footerBar.BaglantiyiTestEt();
            ModulAc("Dashboard");
        }

        private void ArayuzuOlustur()
        {
            AutoScaleMode = AutoScaleMode.None;
            WindowState = FormWindowState.Maximized;
            MinimumSize = new Size(1024, 640);
            StartPosition = FormStartPosition.CenterScreen;
            Text = "StayFit — Spor Kurs Merkezi Otomasyonu";
            BackColor = UiTheme.PageBg;
            Controls.Clear();

            // 1. Alt Durum Çubuğu (28 px, #071630)
            _footerBar = new StatusFooterBar();

            // 2. Sol Sidebar (DPI ve en uzun menü/slogan metnine göre güvenli genişlik)
            GradientSidebarPanel sidebar = new()
            {
                Dock = DockStyle.Left,
                Width = Math.Max(220, LogicalToDeviceUnits(220)),
                BackColor = UiTheme.NavyTop,
                Padding = new Padding(8, 8, 8, 4)
            };
            _sidebar = sidebar;

            StayFitBrandPanel brandPanel = new();
            _brandPanel = brandPanel;
            SidebarWaveFooter waveFooter = new();

            Panel menuHost = new()
            {
                Dock = DockStyle.Fill,
                AutoScroll = true,
                BackColor = UiTheme.NavyTop,
                Padding = new Padding(0, 6, 0, 6)
            };

            (string key, string ad, StayFitIcon ikon, string baslik, string altBaslik, Func<UserControl> factory)[] menuler =
            [
                ("Dashboard",        "Ana Sayfa",         StayFitIcon.Home,      "Ana Sayfa",                "StayFit Spor Kurs Merkezi Genel Bakış",                                 () => new DashboardControl(ModulAc)),
                ("Uyeler",           "Üyeler",            StayFitIcon.Users,     "Üye Yönetimi",             "Üye kayıt, güncelleme, pasife alma ve yeniden aktifleştirme işlemleri", () => new UyelerControl()),
                ("Tanimlar",         "Tanımlar",          StayFitIcon.Settings,  "Temel Tanımlar",           "Branşlar, sahalar, yaş grupları ve eğitmen yönetimi",                   () => new TanimlarControl()),
                ("KursGruplari",     "Kurs Grupları",     StayFitIcon.Calendar,  "Kurs Grupları & Program",  "Haftalık ders programı, eğitmen atamaları ve kontenjan takibi",         () => new KursGruplariControl()),
                ("KursKayitlari",    "Kurs Kayıtları",    StayFitIcon.Clipboard, "Kurs Kayıtları & Yoklama", "Üye kurs kayıtları, yaş/kontenjan kontrolü ve ders katılımı işleme",    () => new KursKayitlariControl()),
                ("SahaKiralamalari", "Saha Kiralamaları", StayFitIcon.Court,     "Saha Kiralamaları",        "Tenis & voleybol saha rezervasyonları, çakışma kontrolü ve ücretleme",  () => new SahaKiralamalariControl()),
                ("Raporlar",         "Raporlar",          StayFitIcon.Chart,     "Özel Sorgular & Raporlar", "9 analitik rapor, dönemsel filtreleme, görsel grafik ve CSV aktarımı",  () => new RaporlarControl()),
                ("Loglar",           "Sistem Logları",    StayFitIcon.Log,       "Sistem & Denetim Logları", "İşlem geçmişi, branş fiyat değişimleri ve pasife alınan üye kayıtları", () => new LoglarControl())
            ];

            // Çıkış butonu + ayırıcı çizgi (altta)
            SidebarNavButton btnCikis = new()
            {
                Text = "Çıkış",
                IconType = StayFitIcon.Exit,
                ModuleKey = "Cikis",
                BackColor = UiTheme.NavyTop
            };
            _btnCikis = btnCikis;
            btnCikis.Click += (_, _) =>
            {
                if (UiTheme.Confirm("Uygulamadan çıkmak istiyor musunuz?", "Çıkış Onayı"))
                    Close();
            };

            Panel exitDivider = new()
            {
                Dock = DockStyle.Top,
                Height = 10,
                BackColor = UiTheme.NavyTop
            };
            exitDivider.Paint += (s, e) =>
            {
                if (s is not Control c) return;
                using Pen pen = new(Color.FromArgb(35, 65, 115), 1);
                e.Graphics.DrawLine(pen, 6, 5, c.Width - 6, 5);
            };

            menuHost.Controls.Add(btnCikis);
            menuHost.Controls.Add(exitDivider);

            for (int i = menuler.Length - 1; i >= 0; i--)
            {
                var (key, ad, ikon, baslik, altBaslik, factory) = menuler[i];
                _moduller[key] = (baslik, altBaslik, factory());

                SidebarNavButton navBtn = new()
                {
                    Text = ad,
                    IconType = ikon,
                    ModuleKey = key,
                    BackColor = UiTheme.NavyTop
                };
                navBtn.Click += (_, _) => ModulAc(key);

                _navButtons.Add(navBtn);
                menuHost.Controls.Add(navBtn);
            }

            sidebar.Controls.Add(menuHost);
            sidebar.Controls.Add(brandPanel);
            sidebar.Controls.Add(waveFooter);

            // 3. Sağ İçerik Kabuğu (Alt sayfalarda kompakt başlık çubuğu + Dock=Fill içerik alanı)
            Panel rightShell = new()
            {
                Dock = DockStyle.Fill,
                BackColor = UiTheme.PageBg
            };

            _moduleHeaderBar = new Panel
            {
                Dock = DockStyle.Top,
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                MinimumSize = new Size(0, 44),
                BackColor = UiTheme.CardTop,
                Padding = new Padding(14, 7, 14, 7)
            };
            _moduleHeaderBar.Paint += (s, e) =>
            {
                if (s is not Panel p) return;
                using Pen pen = new(UiTheme.BorderColor, 1);
                e.Graphics.DrawLine(pen, 0, p.Height - 1, p.Width, p.Height - 1);
                using SolidBrush accent = new(UiTheme.GreenTop);
                e.Graphics.FillRectangle(accent, 0, 0, 4, p.Height);
            };

            TableLayoutPanel headerLayout = new()
            {
                Dock = DockStyle.Top,
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                ColumnCount = 2,
                RowCount = 1,
                BackColor = UiTheme.CardTop,
                Margin = Padding.Empty
            };
            headerLayout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100f));
            headerLayout.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            headerLayout.RowStyles.Add(new RowStyle(SizeType.AutoSize));

            TableLayoutPanel titleStack = new()
            {
                Dock = DockStyle.Fill,
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                ColumnCount = 1,
                RowCount = 2,
                BackColor = UiTheme.CardTop,
                Margin = Padding.Empty
            };
            titleStack.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100f));
            titleStack.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            titleStack.RowStyles.Add(new RowStyle(SizeType.AutoSize));

            _lblTopBaslik = new Label
            {
                Text = "Ana Sayfa",
                UseMnemonic = false,
                Font = UiTheme.HeaderTitleFont,
                ForeColor = UiTheme.TextDark,
                AutoSize = true,
                Margin = new Padding(0, 0, 0, 1)
            };
            _lblTopAltBaslik = new Label
            {
                Text = "",
                UseMnemonic = false,
                Font = UiTheme.HeaderSubFont,
                ForeColor = UiTheme.TextMuted,
                AutoSize = true,
                Margin = Padding.Empty
            };
            titleStack.Controls.Add(_lblTopBaslik, 0, 0);
            titleStack.Controls.Add(_lblTopAltBaslik, 0, 1);

            RoundedButton btnYenile = UiTheme.CreateSecondaryButton("Yenile", 84, 30);
            btnYenile.Anchor = AnchorStyles.Right;
            btnYenile.Margin = new Padding(8, 3, 0, 3);
            btnYenile.Click += (_, _) => AktifModuluYenile();

            headerLayout.Controls.Add(titleStack, 0, 0);
            headerLayout.Controls.Add(btnYenile, 1, 0);
            _moduleHeaderBar.Controls.Add(headerLayout);

            _icerikPanel = new Panel
            {
                Dock = DockStyle.Fill,
                BackColor = UiTheme.PageBg,
                Padding = new Padding(10, 8, 10, 8),
                AutoScroll = true
            };

            rightShell.Controls.Add(_icerikPanel);
            rightShell.Controls.Add(_moduleHeaderBar);

            Controls.Add(rightShell);
            Controls.Add(sidebar);
            Controls.Add(_footerBar);

            UpdateSidebarDimensions();
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            UpdateSidebarDimensions();
        }

        protected override void OnDpiChanged(DpiChangedEventArgs e)
        {
            base.OnDpiChanged(e);
            UpdateSidebarDimensions();
        }

        private void UpdateSidebarDimensions()
        {
            if (_sidebar == null || _brandPanel == null) return;

            int padX = Math.Max(6, LogicalToDeviceUnits(8));
            int padTop = Math.Max(6, LogicalToDeviceUnits(8));
            int padBottom = Math.Max(4, LogicalToDeviceUnits(4));
            _sidebar.Padding = new Padding(padX, padTop, padX, padBottom);

            int requiredInner = _brandPanel.GetRequiredWidth();
            foreach (SidebarNavButton btn in _navButtons)
                requiredInner = Math.Max(requiredInner, btn.GetRequiredWidth());
            if (_btnCikis != null)
                requiredInner = Math.Max(requiredInner, _btnCikis.GetRequiredWidth());

            int safety = Math.Max(12, LogicalToDeviceUnits(14));
            int desiredWidth = Math.Max(LogicalToDeviceUnits(216), requiredInner + _sidebar.Padding.Horizontal + safety);
            if (_sidebar.Width != desiredWidth)
                _sidebar.Width = desiredWidth;
        }

        public void ModulAc(string key)
        {
            if (!_moduller.TryGetValue(key, out var modul)) return;
            _aktifModulKey = key;

            // Ana Sayfa kendi Hero Banner'ını gösterdiği için üst başlık çubuğu yalnızca diğer 7 modülde görünür
            _moduleHeaderBar.Visible = !string.Equals(key, "Dashboard", StringComparison.OrdinalIgnoreCase);
            _lblTopBaslik.Text = modul.Baslik;
            _lblTopAltBaslik.Text = modul.AltBaslik;

            foreach (SidebarNavButton nav in _navButtons)
                nav.IsActive = string.Equals(nav.ModuleKey, key, StringComparison.OrdinalIgnoreCase);

            _icerikPanel.SuspendLayout();
            _icerikPanel.Controls.Clear();
            modul.Kontrol.Dock = DockStyle.Fill;
            _icerikPanel.Controls.Add(modul.Kontrol);
            _icerikPanel.ResumeLayout();

            AktifModuluYenile();
        }

        private void AktifModuluYenile()
        {
            if (_moduller.TryGetValue(_aktifModulKey, out var modul)
                && modul.Kontrol is IRefreshableView yenilenebilir)
            {
                yenilenebilir.VerileriYenile();
            }
        }

        private sealed class GradientSidebarPanel : Panel
        {
            public GradientSidebarPanel()
            {
                SetStyle(ControlStyles.OptimizedDoubleBuffer | ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            }

            protected override void OnPaintBackground(PaintEventArgs e)
            {
                Rectangle rect = ClientRectangle;
                if (rect.Width <= 0 || rect.Height <= 0) return;
                using LinearGradientBrush brush = new(rect, UiTheme.NavyTop, UiTheme.NavyBottom, LinearGradientMode.Vertical);
                e.Graphics.FillRectangle(brush, rect);
            }
        }
    }
}
