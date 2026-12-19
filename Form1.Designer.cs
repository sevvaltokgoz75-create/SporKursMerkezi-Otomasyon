namespace SporKursMerkeziOtomasyon
{
    partial class Form1
    {
        private System.ComponentModel.IContainer components = null;

        protected override void Dispose(bool disposing)
        {
            if (disposing && (components != null))
            {
                components.Dispose();
            }
            base.Dispose(disposing);
        }

        #region Windows Form Designer generated code

        private void InitializeComponent()
        {
            SuspendLayout();
            AutoScaleMode = AutoScaleMode.None;
            ClientSize = new Size(1280, 740);
            MinimumSize = new Size(1024, 640);
            Name = "Form1";
            StartPosition = FormStartPosition.CenterScreen;
            Text = "StayFit — Spor Kurs Merkezi Otomasyonu";
            WindowState = FormWindowState.Maximized;
            Load += Form1_Load;
            ResumeLayout(false);
        }

        #endregion
    }
}
