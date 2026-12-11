# Draws the app icon (fan inside an RGB ring) -> app.ico (16..256 px) and wwwroot\icon.png.
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.IO;
public static class IconArt {
    static Color Hue(double h, int a = 255) {
        h = (h % 360 + 360) % 360; double x = 1 - Math.Abs(h / 60 % 2 - 1);
        double r = 0, g = 0, b = 0;
        if (h < 60) { r = 1; g = x; } else if (h < 120) { r = x; g = 1; } else if (h < 180) { g = 1; b = x; }
        else if (h < 240) { g = x; b = 1; } else if (h < 300) { r = x; b = 1; } else { r = 1; b = x; }
        return Color.FromArgb(a, (int)(r * 255), (int)(g * 255), (int)(b * 255));
    }
    public static Bitmap Draw() {
        const int S = 256; var bmp = new Bitmap(S, S);
        using (var g = Graphics.FromImage(bmp)) {
        g.SmoothingMode = SmoothingMode.AntiAlias; g.Clear(Color.Transparent);
        // rounded dark tile
        using (var path = new GraphicsPath()) {
            int r = 56, m = 8; var rc = new Rectangle(m, m, S - 2 * m, S - 2 * m);
            path.AddArc(rc.X, rc.Y, r, r, 180, 90); path.AddArc(rc.Right - r, rc.Y, r, r, 270, 90);
            path.AddArc(rc.Right - r, rc.Bottom - r, r, r, 0, 90); path.AddArc(rc.X, rc.Bottom - r, r, r, 90, 90); path.CloseFigure();
            using (var bg = new LinearGradientBrush(rc, Color.FromArgb(255, 34, 38, 60), Color.FromArgb(255, 10, 11, 20), 60f)) g.FillPath(bg, path);
        }
        var c = new PointF(S / 2f, S / 2f);
        // glow + RGB ring
        // ring of thin concentric circles: solid core, soft fading glow around it
        using (var pen = new Pen(Color.Black, 1.6f)) for (int d = -18; d <= 18; d++) {
            int ad = Math.Abs(d); int a = ad <= 8 ? 255 : (int)(80 * (1 - (ad - 8) / 10.0)); float R = 86 + d;
            for (int i = 0; i < 360; i++) { pen.Color = Hue(i + 200, a); g.DrawArc(pen, c.X - R, c.Y - R, 2 * R, 2 * R, i - 90.6f, 1.4f); }
        }
        // fan blades
        for (int k = 0; k < 7; k++) {
            var st = g.Save();
            g.TranslateTransform(c.X, c.Y); g.RotateTransform(k * 360f / 7);
            using (var blade = new GraphicsPath()) {
            blade.AddBezier(0, -8, 22, -40, 58, -40, 66, -8);
            blade.AddBezier(66, -8, 52, 2, 24, 8, 0, 8);
            blade.CloseFigure();
            using (var br = new LinearGradientBrush(new PointF(0, 0), new PointF(66, -20), Color.FromArgb(255, 245, 247, 255), Color.FromArgb(255, 150, 160, 200))) g.FillPath(br, blade);
            }
            g.Restore(st);
        }
        using (var hub = new SolidBrush(Color.FromArgb(255, 20, 22, 36))) g.FillEllipse(hub, c.X - 20, c.Y - 20, 40, 40);
        using (var hubRing = new Pen(Color.FromArgb(255, 230, 235, 255), 5)) g.DrawEllipse(hubRing, c.X - 20, c.Y - 20, 40, 40);
        }
        return bmp;
    }
    public static byte[] Png(Bitmap src, int size) {
        using (var b = new Bitmap(size, size)) {
        using (var g = Graphics.FromImage(b)) { g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.SmoothingMode = SmoothingMode.AntiAlias; g.DrawImage(src, 0, 0, size, size); }
        using (var ms = new MemoryStream()) { b.Save(ms, System.Drawing.Imaging.ImageFormat.Png); return ms.ToArray(); }
        }
    }
    public static void Save(string ico, string png) {
        using (var art = Draw()) {
        int[] sizes = { 16, 20, 24, 32, 40, 48, 64, 128, 256 };
        var images = Array.ConvertAll(sizes, s => Png(art, s));
        using (var w = new BinaryWriter(File.Create(ico))) {
        w.Write((short)0); w.Write((short)1); w.Write((short)sizes.Length);
        int offset = 6 + 16 * sizes.Length;
        for (int i = 0; i < sizes.Length; i++) {
            w.Write((byte)(sizes[i] % 256)); w.Write((byte)(sizes[i] % 256)); w.Write((byte)0); w.Write((byte)0);
            w.Write((short)1); w.Write((short)32); w.Write(images[i].Length); w.Write(offset); offset += images[i].Length;
        }
        foreach (var img in images) w.Write(img);
        }
        File.WriteAllBytes(png, Png(art, 256));
        }
    }
}
"@
$root = Split-Path $PSScriptRoot
New-Item -ItemType Directory -Force (Join-Path $root 'wwwroot') | Out-Null
[IconArt]::Save((Join-Path $root 'app.ico'), (Join-Path $root 'wwwroot\icon.png'))
"ok"
