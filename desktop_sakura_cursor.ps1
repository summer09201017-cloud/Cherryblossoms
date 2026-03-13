param([switch]$CompileOnly)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$source = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public sealed class SakuraParticle
{
    public float X;
    public float Y;
    public float VX;
    public float VY;
    public float Size;
    public float Life;
    public float Age;
    public float Rotation;
    public float Spin;
    public float Drag;
    public float Opacity;
    public float Phase;
    public float FlutterAmp;
    public float FlutterHz;
    public Color Color;
}

public sealed class SakuraOverlayForm : Form
{
    private readonly Timer timer = new Timer();
    private readonly List<SakuraParticle> particles = new List<SakuraParticle>(1200);
    private readonly Random rng = new Random();
    private readonly Rectangle virtualBounds;
    private readonly Color transparentKeyColor = Color.FromArgb(1, 2, 1);

    private PointF prevCursor;
    private bool hasPrev;
    private DateTime prevTime;

    private const int MaxParticles = 900;
    private const float Gravity = 22f;
    private const float WindStrength = 11f;

    private readonly Color[] palette = new Color[]
    {
        Color.FromArgb(247, 224, 236),
        Color.FromArgb(255, 236, 244),
        Color.FromArgb(245, 205, 222),
        Color.FromArgb(255, 241, 250)
    };

    private const int VK_ESCAPE = 0x1B;

    [DllImport("user32.dll")]
    private static extern short GetAsyncKeyState(int vKey);

    public SakuraOverlayForm()
    {
        virtualBounds = SystemInformation.VirtualScreen;
        StartPosition = FormStartPosition.Manual;
        Bounds = virtualBounds;
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        DoubleBuffered = true;
        BackColor = transparentKeyColor;
        TransparencyKey = transparentKeyColor;
        SetStyle(
            ControlStyles.AllPaintingInWmPaint |
            ControlStyles.UserPaint |
            ControlStyles.OptimizedDoubleBuffer,
            true
        );

        prevTime = DateTime.UtcNow;

        timer.Interval = 16;
        timer.Tick += OnTick;
        timer.Start();
    }

    protected override CreateParams CreateParams
    {
        get
        {
            const int WS_EX_TRANSPARENT = 0x20;
            const int WS_EX_LAYERED = 0x80000;
            const int WS_EX_TOOLWINDOW = 0x80;

            CreateParams cp = base.CreateParams;
            cp.ExStyle |= WS_EX_TRANSPARENT | WS_EX_LAYERED | WS_EX_TOOLWINDOW;
            return cp;
        }
    }

    private float Rand(float min, float max)
    {
        return (float)(min + (rng.NextDouble() * (max - min)));
    }

    private static float Clamp(float value, float min, float max)
    {
        if (value < min) return min;
        if (value > max) return max;
        return value;
    }

    private static int ClampInt(int value, int min, int max)
    {
        if (value < min) return min;
        if (value > max) return max;
        return value;
    }

    private void SpawnBurst(float x, float y, float strength)
    {
        int total = ClampInt((int)(14f * strength), 4, 22);
        for (int i = 0; i < total; i++)
        {
            SpawnParticle(x, y, Rand(180f, 420f) * strength, Rand(0f, (float)Math.PI * 2f));
        }
    }

    private void SpawnParticle(float x, float y, float speed, float direction)
    {
        if (particles.Count >= MaxParticles)
        {
            return;
        }

        float launch = Math.Min(340f, 36f + speed * 0.24f);
        float angle = direction + (float)Math.PI + Rand(-0.9f, 0.9f);

        SakuraParticle p = new SakuraParticle();
        p.X = x + Rand(-4f, 4f);
        p.Y = y + Rand(-4f, 4f);
        p.VX = (float)Math.Cos(angle) * launch * Rand(0.45f, 1.03f) + Rand(-20f, 20f);
        p.VY = (float)Math.Sin(angle) * launch * Rand(0.35f, 0.92f) - Rand(4f, 26f);
        p.Life = Rand(2.8f, 5.0f);
        p.Size = Rand(15f, 24f);
        p.Rotation = Rand(0f, 360f);
        p.Spin = Rand(-75f, 75f);
        p.Drag = Rand(0.916f, 0.965f);
        p.Phase = Rand(0f, (float)Math.PI * 2f);
        p.FlutterAmp = Rand(0.08f, 0.23f);
        p.FlutterHz = Rand(1.35f, 2.75f);
        p.Opacity = Rand(0.58f, 0.96f);
        p.Color = palette[rng.Next(palette.Length)];
        particles.Add(p);
    }

    private float WindAt(float x, float y, float time, float phase)
    {
        float longWave = (float)Math.Sin(time * 0.56f + y * 0.012f + phase);
        float shortWave = (float)Math.Cos(time * 1.04f + x * 0.007f - phase * 0.68f);
        return (longWave * 0.65f + shortWave * 0.35f) * WindStrength;
    }

    private void OnTick(object sender, EventArgs e)
    {
        if ((GetAsyncKeyState(VK_ESCAPE) & 0x8000) != 0)
        {
            Close();
            return;
        }

        DateTime now = DateTime.UtcNow;
        float dt = (float)(now - prevTime).TotalSeconds;
        dt = Clamp(dt, 0.001f, 0.05f);
        prevTime = now;

        float time = (float)now.TimeOfDay.TotalSeconds;

        Point cursor = Cursor.Position;
        float x = cursor.X - virtualBounds.X;
        float y = cursor.Y - virtualBounds.Y;

        if (!hasPrev)
        {
            prevCursor = new PointF(x, y);
            hasPrev = true;
            SpawnBurst(x, y, 0.5f);
        }

        float dx = x - prevCursor.X;
        float dy = y - prevCursor.Y;
        float dist = (float)Math.Sqrt(dx * dx + dy * dy);

        if (dist > 0.3f)
        {
            float direction = (float)Math.Atan2(dy, dx);
            float speed = dist / dt;
            int total = ClampInt((int)Math.Round(dist * 0.27f + speed * 0.009f), 1, 28);

            for (int i = 0; i < total; i++)
            {
                float t = (i + 1f) / total;
                SpawnParticle(prevCursor.X + dx * t, prevCursor.Y + dy * t, speed, direction);
            }
        }

        prevCursor = new PointF(x, y);

        for (int i = particles.Count - 1; i >= 0; i--)
        {
            SakuraParticle p = particles[i];
            p.Age += dt;

            if (p.Age >= p.Life)
            {
                particles.RemoveAt(i);
                continue;
            }

            float wind = WindAt(p.X, p.Y, time, p.Phase);
            p.VX += wind * dt;
            p.VY += Gravity * dt;

            float damp = (float)Math.Pow(p.Drag, dt * 60f);
            p.VX *= damp;
            p.VY *= (float)Math.Pow(0.986f, dt * 60f);

            float flutter = (float)Math.Sin(p.Phase + p.Age * p.FlutterHz * Math.PI * 2f) * p.FlutterAmp;
            p.X += (p.VX + flutter * 11f) * dt;
            p.Y += p.VY * dt;
            p.Rotation += p.Spin * dt;

            if (
                p.X < -120f || p.X > virtualBounds.Width + 120f ||
                p.Y < -120f || p.Y > virtualBounds.Height + 120f
            )
            {
                particles.RemoveAt(i);
            }
        }

        Invalidate();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        e.Graphics.CompositingQuality = CompositingQuality.HighSpeed;
        e.Graphics.Clear(transparentKeyColor);

        for (int i = 0; i < particles.Count; i++)
        {
            DrawBlossom(e.Graphics, particles[i]);
        }
    }

    private void DrawBlossom(Graphics g, SakuraParticle p)
    {
        float progress = p.Age / p.Life;
        float fadeIn = Clamp(progress / 0.09f, 0f, 1f);
        float fadeOut = (float)Math.Pow(1f - progress, 1.62f);
        float alpha = p.Opacity * fadeIn * fadeOut;
        if (alpha <= 0.01f)
        {
            return;
        }

        int a = ClampInt((int)(alpha * 255f), 0, 255);
        Color petalColor = Color.FromArgb(a, p.Color);
        Color highlightColor = Color.FromArgb(ClampInt((int)(a * 0.36f), 0, 255), 255, 255, 255);
        Color coreColor = Color.FromArgb(ClampInt((int)(a * 0.9f), 0, 255), 255, 229, 170);

        float size = p.Size * (1f + 0.14f * (1f - progress));

        GraphicsState baseState = g.Save();
        g.TranslateTransform(p.X, p.Y);
        g.RotateTransform(p.Rotation);

        for (int i = 0; i < 5; i++)
        {
            GraphicsState petalState = g.Save();
            g.RotateTransform(i * 72f);

            using (SolidBrush petalBrush = new SolidBrush(petalColor))
            using (SolidBrush shineBrush = new SolidBrush(highlightColor))
            {
                g.FillEllipse(petalBrush, -size * 0.21f, -size * 0.88f, size * 0.42f, size * 0.72f);
                g.FillEllipse(shineBrush, -size * 0.06f, -size * 0.74f, size * 0.12f, size * 0.28f);
            }

            g.Restore(petalState);
        }

        using (SolidBrush coreBrush = new SolidBrush(coreColor))
        using (SolidBrush dotBrush = new SolidBrush(Color.FromArgb(ClampInt((int)(a * 0.58f), 0, 255), 255, 255, 255)))
        {
            g.FillEllipse(coreBrush, -size * 0.13f, -size * 0.13f, size * 0.26f, size * 0.26f);
            g.FillEllipse(dotBrush, -size * 0.05f, -size * 0.05f, size * 0.1f, size * 0.1f);
        }

        g.Restore(baseState);
    }

    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        timer.Stop();
        timer.Dispose();
        base.OnFormClosed(e);
    }
}

public static class SakuraDesktopOverlay
{
    [STAThread]
    public static void Run()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        using (SakuraOverlayForm form = new SakuraOverlayForm())
        {
            Application.Run(form);
        }
    }
}
"@

Add-Type -TypeDefinition $source -ReferencedAssemblies System.Windows.Forms, System.Drawing
if ($CompileOnly) { Write-Output 'Compile OK'; return }
[SakuraDesktopOverlay]::Run()

