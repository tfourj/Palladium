using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Diagnostics;
using System.IO;
using Microsoft.Win32;

namespace Palladium;

public partial class Main : Window
{
    readonly string root = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, ".."));
    readonly string config = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PalladiumWindows", "settings.txt");
    Process running;
    string mode = "Video";
    bool cancelled;
    readonly Queue<string[]> queue = new();
    [STAThread] public static void MainEntry() => new Application().Run(new Main());
    void SelectMode(int i)
    {
        mode = ((Button)Modes.Children[i]).Content.ToString();
        Quality.IsEnabled = i < 2;
        Format.IsEnabled = i == 2;
        Options.IsEnabled = i != 3;
        Quick.IsEnabled = i != 3;
        if (i == 3) Toggle(false);
        Quick.ToolTip = i == 2 ? "Audioformat" : "Maximale Auflösung";
    }
    void Toggle(bool open)
    {
        Details.Visibility = open ? Visibility.Visible : Visibility.Collapsed;
        Chevron.RenderTransform = new RotateTransform(open ? 180 : 0);
    }
    readonly List<string> history = new();
    void Menu(Button owner, IEnumerable<string> entries, Action<string> choose)
    {
        var menu = new ContextMenu { PlacementTarget = owner, Background = new SolidColorBrush(Color.FromRgb(40, 41, 46)), Foreground = Brushes.White, BorderThickness = new Thickness(0) };
        foreach (var text in entries)
        {
            var item = new MenuItem { Header = new TextBlock { Text = text, MaxWidth = 320, TextTrimming = TextTrimming.CharacterEllipsis }, Padding = new Thickness(10, 6, 10, 6) };
            item.Click += (_, _) => choose(text);
            menu.Items.Add(item);
        }
        menu.IsOpen = true;
    }
    void SelectPage(int i)
    {
        for (int j = 0; j < 4; j++) Pages.Children[j].Visibility = i == j ? Visibility.Visible : Visibility.Collapsed;
        if (i == 1) RefreshFiles();
    }
    void RefreshFiles()
    {
        try
        {
            Files.ItemsSource = Directory.Exists(Folder.Text) ? new DirectoryInfo(Folder.Text).EnumerateFiles("*", new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true, AttributesToSkip = FileAttributes.ReparsePoint }).OrderByDescending(f => f.LastWriteTimeUtc).Take(500).Select(f => Path.GetRelativePath(Folder.Text, f.FullName)).ToArray() : Array.Empty<string>();
            Empty.Visibility = Files.Items.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
        }
        catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; }
    }
    void Setup(Panel bar, Action<int> select, int index)
    {
        var buttons = bar.Children.Cast<Button>().ToList();
        foreach (var b in buttons) b.Click += (_, _) =>
        {
            foreach (var other in buttons)
            {
                bool nav = bar == Nav;
                other.Tag = new CornerRadius(nav ? 26 : 14);
                other.Background = other != b ? Brushes.Transparent : new SolidColorBrush(nav ? Color.FromRgb(52, 55, 62) : Color.FromRgb(105, 106, 112));
                other.Foreground = nav && other == b ? new SolidColorBrush(Color.FromRgb(20, 178, 255)) : Brushes.White;
            }
            select(buttons.IndexOf(b));
        };
        buttons[index].RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
    }
    [System.Runtime.InteropServices.DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
    public Main()
    {
        InitializeComponent();
        SourceInitialized += (_, _) => { int value = 1; DwmSetWindowAttribute(new System.Windows.Interop.WindowInteropHelper(this).Handle, 20, ref value, 4); };
        Options.Click += (_, _) => Toggle(Details.Visibility != Visibility.Visible);
        History.Click += (_, _) =>
        {
            if (history.Count == 0) { Menu(History, new[] { "Noch keine Links in dieser Sitzung" }, _ => { }); return; }
            Menu(History, history, x => Url.Text = x);
        };
        Quick.Click += (_, _) =>
        {
            var box = mode == "Audio" ? Format : Quality;
            Menu(Quick, box.Items.Cast<string>(), x => { box.SelectedItem = x; Toggle(true); });
        };
        Quality.ItemsSource = new[] { "Beste", "2160", "1440", "1080", "720", "480", "360" };
        Format.ItemsSource = new[] { "mp3", "m4a", "flac", "opus", "wav" };
        Quality.SelectedIndex = Format.SelectedIndex = 0;
        Folder.Text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads", "Palladium");
        try
        {
            if (!Environment.GetCommandLineArgs().Contains("--preview") && File.Exists(config))
            {
                var c = File.ReadAllLines(config);
                if (c.Length == 6)
                {
                    Folder.Text = c[0]; Quality.Text = c[1]; Format.Text = c[2];
                    Subs.IsChecked = c[3] == "True"; Cover.IsChecked = c[4] == "True"; Playlist.IsChecked = c[5] == "True";
                }
            }
        }
        catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; }
        Setup(Nav, SelectPage, 0); Setup(Modes, SelectMode, 0);
        Url.TextChanged += (_, _) =>
        {
            PasteIcon.Visibility = Url.Text.Length == 0 ? Visibility.Visible : Visibility.Collapsed;
            Cross.Visibility = Url.Text.Length == 0 ? Visibility.Collapsed : Visibility.Visible;
            Paste.ToolTip = Url.Text.Length == 0 ? "Einfügen" : "Löschen";
            Go.Background = new SolidColorBrush(Url.Text.Trim().Length > 0 ? Color.FromRgb(0, 138, 227) : Color.FromRgb(105, 106, 112));
            Hint.Visibility = Url.Text.Length == 0 ? Visibility.Visible : Visibility.Hidden; Go.IsEnabled = Url.Text.Trim().Length > 0;
        };
        Go.IsEnabled = false; Go.Background = new SolidColorBrush(Color.FromRgb(105, 106, 112));
        Paste.Click += (_, _) => { try { if (Url.Text.Length > 0) { Url.Clear(); return; } Url.Text = Clipboard.GetText().Trim(); } catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; } };
        CopyPath.Click += (_, _) => { try { Clipboard.SetText(Folder.Text); Feedback.Visibility = Visibility.Visible; Status.Text = "Pfad kopiert"; } catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; } };
        Choose.Click += (_, _) => { var d = new OpenFolderDialog(); if (d.ShowDialog(this) == true) Folder.Text = d.FolderName; };
        Import.Click += (_, _) => { var d = new OpenFileDialog { Filter = "Cookies|*.txt" }; if (d.ShowDialog(this) == true) Cookies.Text = d.FileName; };
        Clear.Click += (_, _) => Cookies.Text = "";
        Go.Click += (_, _) => Enqueue();
        Url.KeyDown += (_, e) => { if (e.Key == System.Windows.Input.Key.Enter) Enqueue(); };
        Stop.Click += (_, _) => Cancel();
        Closing += (_, e) =>
        {
            if (running != null && MessageBox.Show(this, "Downloads abbrechen und Palladium schließen?", "Palladium", MessageBoxButton.YesNo) != MessageBoxResult.Yes) { e.Cancel = true; return; }
            queue.Clear(); Cancel();
            try { Directory.CreateDirectory(Path.GetDirectoryName(config)); File.WriteAllLines(config, new[] { Folder.Text, Quality.Text, Format.Text, Subs.IsChecked.ToString(), Cover.IsChecked.ToString(), Playlist.IsChecked.ToString() }); } catch (IOException) { }
        };
        Versions.Text = "Palladium für Windows  ·  Inoffizielle Vorschau\nNach Palladium von TfourJ  ·  GPLv3\n\nyt-dlp 2026.12.12   ·   gallery-dl 1.32.23\nFFmpeg 9.0.2\n\nCookies gelten nur für diese Sitzung. Die Werkzeuge können die ausgewählte Datei aktualisieren.";
    }
    void Cancel()
    {
        try { if (running != null && !running.HasExited) { cancelled = true; running.Kill(true); } } catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; }
    }
    static string Flag(CheckBox c) => c.IsChecked == true ? "1" : "0";
    async void Enqueue()
    {
        if (!Uri.TryCreate(Url.Text.Trim(), UriKind.Absolute, out var url) || url.Scheme is not ("http" or "https") || url.Host.Length == 0) { Feedback.Visibility = Visibility.Visible; Status.Text = "Bitte einen HTTP- oder HTTPS-Link eingeben."; return; }
        history.Remove(url.AbsoluteUri); history.Insert(0, url.AbsoluteUri);
        if (history.Count > 25) history.RemoveAt(25);
        queue.Enqueue(new[] { mode, Quality.Text, Format.Text, Flag(Subs), Flag(Cover), Flag(Playlist), Folder.Text, Cookies.Text, url.AbsoluteUri });
        Url.Clear();
        if (running != null) { Feedback.Visibility = Visibility.Visible; Status.Text = $"Download läuft · {queue.Count} warten"; return; }
        GoLabel.Text = "Einreihen"; Stop.Visibility = Visibility.Visible;
        while (queue.TryDequeue(out var a))
        {
            cancelled = false; Progress.Value = 0; Progress.IsIndeterminate = true;
            Feedback.Visibility = Visibility.Visible; Status.Text = a[0] + " · " + new Uri(a[8]).Host + " · " + queue.Count + " warten";
            using var p = new Process();
            try
            {
                var si = p.StartInfo;
                si.FileName = Path.Combine(root, "runtime", "Scripts", "python.exe");
                si.WorkingDirectory = root; si.UseShellExecute = false; si.CreateNoWindow = true;
                si.RedirectStandardError = si.RedirectStandardOutput = true;
                si.StandardOutputEncoding = si.StandardErrorEncoding = System.Text.Encoding.UTF8;
                foreach (var arg in new[] { "-I", "-u", "-X", "utf8", Path.Combine(root, "worker.py") }.Concat(a)) si.ArgumentList.Add(arg);
                DataReceivedEventHandler line = (_, e) =>
                {
                    if (e.Data is string s) Dispatcher.InvokeAsync(() =>
                    {
                        if (s.StartsWith("@ ") && int.TryParse(s[2..], out int n)) { Progress.IsIndeterminate = false; Progress.Value = Math.Clamp(n, 0, 100); }
                        else if (!s.StartsWith("[download]") || !s.Contains('%'))
                        {
                            if (Log.Text.Length > 120000) Log.Clear();
                            Log.AppendText(s + "\n"); Log.ScrollToEnd();
                        }
                    });
                };
                p.OutputDataReceived += line; p.ErrorDataReceived += line;
                p.Start(); running = p; p.BeginOutputReadLine(); p.BeginErrorReadLine();
                await p.WaitForExitAsync();
                Feedback.Visibility = Visibility.Visible; Status.Text = cancelled ? "Abgebrochen" : p.ExitCode == 0 ? "Gespeichert in " + a[6] : "Fehler · Details in der Konsole";
                Progress.Value = p.ExitCode == 0 ? 100 : 0;
                if (Pages.Children[1].IsVisible) RefreshFiles();
            }
            catch (Exception e) { Feedback.Visibility = Visibility.Visible; Status.Text = e.Message; Log.AppendText(e.ToString()); }
            finally { running = null; Progress.IsIndeterminate = false; }
        }
        GoLabel.Text = "Herunterladen"; Stop.Visibility = Visibility.Collapsed;
    }
}
class Entry
{
    [STAThread]
    public static void Main(string[] args)
    {
        if (!args.Contains("--preview")) { Palladium.Main.MainEntry(); return; }
        AppDomain.CurrentDomain.UnhandledException += (_, e) => File.WriteAllText("result.txt", e.ExceptionObject.ToString());
        var app = new Application();
        var w = new Palladium.Main();
        w.Show();
        w.UpdateLayout();
        var view = (FrameworkElement)w.Content;
        var bmp = new RenderTargetBitmap((int)view.ActualWidth, (int)view.ActualHeight, 96, 96, PixelFormats.Pbgra32);
        bmp.Render(view);
        var enc = new PngBitmapEncoder(); enc.Frames.Add(BitmapFrame.Create(bmp));
        using var output = File.Create("preview.png"); enc.Save(output); output.Close();
        if (args.Length == 2 && int.TryParse(args[1], out int port))
        {
            w.Dispatcher.InvokeAsync(() =>
            {
                w.Folder.Text = Path.Combine(Environment.CurrentDirectory, "ui-test");
                w.Cookies.Text = ""; w.Subs.IsChecked = w.Cover.IsChecked = false;
                w.Url.Text = $"http://127.0.0.1:{port}/sample.mp4";
                w.Go.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
                ((Button)w.Modes.Children[3]).RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
                w.Url.Text = $"http://127.0.0.1:{port}/sample.png";
                w.Go.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
                var timer = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromMilliseconds(100) };
                timer.Tick += (_, _) =>
                {
                    if (w.Stop.Visibility == Visibility.Collapsed)
                    {
                        File.WriteAllText("result.txt", w.Status.Text + "\n" + w.Log.Text);
                        Environment.Exit(w.Status.Text.StartsWith("Gespeichert") ? 0 : 1);
                    }
                };
                timer.Start();
            }); app.Run(); return;
        }
        Environment.Exit(0);
    }
}