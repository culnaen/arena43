Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$source = @'
using System;
using System.IO;
using System.Text;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Threading;

public class Arena43 : Form {
    const int ENUM_CURRENT_SETTINGS = -1;
    const int DM_BITSPERPEL = 0x40000, DM_PELSWIDTH = 0x80000, DM_PELSHEIGHT = 0x100000, DM_DISPLAYFREQUENCY = 0x400000, DM_DISPLAYFIXEDOUTPUT = 0x20000000;
    const int CDS_TEST = 2;
    const int DISP_CHANGE_SUCCESSFUL = 0;
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)]
    struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName;
        public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
        public int dmFields, dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
        public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
        public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
    }
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)]
    struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceKey;
    }
    [DllImport("user32.dll", CharSet=CharSet.Ansi)] static extern bool EnumDisplaySettings(string device, int mode, ref DEVMODE devMode);
    [DllImport("user32.dll", CharSet=CharSet.Ansi)] static extern int ChangeDisplaySettingsEx(string device, ref DEVMODE devMode, IntPtr hwnd, int flags, IntPtr param);
    [DllImport("user32.dll", CharSet=CharSet.Ansi)] static extern bool EnumDisplayDevices(string device, uint index, ref DISPLAY_DEVICE display, int flags);
    static DEVMODE NewMode() { DEVMODE m = new DEVMODE(); m.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE)); return m; }
    static string PrimaryDevice() {
        for (uint i=0; i<32; i++) { DISPLAY_DEVICE d = new DISPLAY_DEVICE(); d.cb=Marshal.SizeOf(typeof(DISPLAY_DEVICE)); if (!EnumDisplayDevices(null,i,ref d,0)) break; if ((d.StateFlags & 4)!=0 && (d.StateFlags & 1)!=0) return d.DeviceName; }
        throw new Exception("Could not identify the primary display.");
    }
    static DEVMODE Current(string device) { DEVMODE m=NewMode(); if (!EnumDisplaySettings(device,ENUM_CURRENT_SETTINGS,ref m)) throw new Exception("Could not read the current display settings."); return m; }
    static readonly string Dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Arena43");
    static readonly string Recovery = Path.Combine(Dir,"restore.txt");
    static readonly string Config = Path.Combine(Dir,"config.txt");
    TextBox path = new TextBox(), names = new TextBox();
    Button start = new Button(), restore = new Button(), browse = new Button();
    Label status = new Label();
    System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
    bool active=false, seen=false; DateTime lastSeen; string device; DEVMODE original;
    public Arena43() {
        Text="Arena 4:3 Launcher"; ClientSize=new Size(650,305); FormBorderStyle=FormBorderStyle.FixedDialog; MaximizeBox=false; StartPosition=FormStartPosition.CenterScreen;
        Controls.Add(new Label { Text="Game, launcher, or Steam shortcut (.exe / .url):", AutoSize=true, Location=new Point(16,18) });
        path.SetBounds(19,40,520,25); Controls.Add(path);
        browse.Text="Browse…"; browse.SetBounds(546,38,86,27); browse.Click += delegate { using (OpenFileDialog d=new OpenFileDialog()) { d.Filter="Applications and shortcuts (*.exe;*.url)|*.exe;*.url|All files (*.*)|*.*"; if(d.ShowDialog()==DialogResult.OK) path.Text=d.FileName; } }; Controls.Add(browse);
        Controls.Add(new Label { Text="Game process names, separated by commas (without .exe):", AutoSize=true, Location=new Point(16,79) });
        names.SetBounds(19,101,613,25); names.Text="UAGame, ArenaBreakoutInfinite"; Controls.Add(names);
        Controls.Add(new Label { Text="Set the target monitor as primary and select fullscreen in the game.", AutoSize=true, Location=new Point(16,138) });
        start.Text="Launch 1440×1080"; start.SetBounds(19,170,215,34); start.Click += StartClick; Controls.Add(start);
        restore.Text="Restore display"; restore.SetBounds(245,170,190,34); restore.Click += RestoreClick; Controls.Add(restore);
        status.SetBounds(19,216,613,70); status.Text="Ready. The previous display mode will be restored after the game exits."; Controls.Add(status);
        timer.Interval=2000; timer.Tick += Tick;
        FormClosing += HandleFormClosing;
        try { if(File.Exists(Config)) { string[] a=File.ReadAllLines(Config); if(a.Length>0) path.Text=a[0]; if(a.Length>1) names.Text=a[1]; } } catch {}
        if(File.Exists(Recovery)) status.Text="Saved display settings found. Click Restore display before launching.";
    }
    static string Encode(string s) { return Convert.ToBase64String(Encoding.UTF8.GetBytes(s)); }
    static string Decode(string s) { return Encoding.UTF8.GetString(Convert.FromBase64String(s)); }
    static void SaveRecovery(string dev, DEVMODE m) {
        Directory.CreateDirectory(Dir);
        File.WriteAllText(Recovery, String.Join("|",new string[]{Encode(dev),m.dmPelsWidth.ToString(),m.dmPelsHeight.ToString(),m.dmBitsPerPel.ToString(),m.dmDisplayFrequency.ToString(),m.dmDisplayFixedOutput.ToString()}));
    }
    static void RestoreSaved() {
        if(!File.Exists(Recovery)) throw new Exception("No saved display settings found.");
        string[] a=File.ReadAllText(Recovery).Split('|'); if(a.Length!=6) throw new Exception("The recovery file is corrupted.");
        string dev=Decode(a[0]); DEVMODE m=NewMode(); m.dmPelsWidth=Int32.Parse(a[1]); m.dmPelsHeight=Int32.Parse(a[2]); m.dmBitsPerPel=Int32.Parse(a[3]); m.dmDisplayFrequency=Int32.Parse(a[4]); m.dmDisplayFixedOutput=Int32.Parse(a[5]);
        m.dmFields=DM_PELSWIDTH|DM_PELSHEIGHT|DM_BITSPERPEL|DM_DISPLAYFREQUENCY|DM_DISPLAYFIXEDOUTPUT;
        int result=ChangeDisplaySettingsEx(dev,ref m,IntPtr.Zero,0,IntPtr.Zero);
        if(result!=0) { m.dmFields &= ~DM_DISPLAYFIXEDOUTPUT; result=ChangeDisplaySettingsEx(dev,ref m,IntPtr.Zero,0,IntPtr.Zero); }
        if(result!=0) throw new Exception("Could not restore the display (code " + result + "). The recovery file has been kept.");
        File.Delete(Recovery);
    }
    static DEVMODE FindMode(string dev, DEVMODE current) {
        DEVMODE best=NewMode(); bool found=false; int score=Int32.MaxValue;
        for(int i=0; ;i++) { DEVMODE m=NewMode(); if(!EnumDisplaySettings(dev,i,ref m)) break;
            if(m.dmPelsWidth!=1440 || m.dmPelsHeight!=1080) continue;
            int s=Math.Abs(m.dmDisplayFrequency-current.dmDisplayFrequency) + (m.dmBitsPerPel==current.dmBitsPerPel ? 0 : 1000);
            if(s<score) { best=m; score=s; found=true; }
        }
        if(!found) throw new Exception("The driver does not offer 1440×1080 on the primary display. Add this resolution in NVIDIA Control Panel if supported.");
        best.dmFields=DM_PELSWIDTH|DM_PELSHEIGHT|DM_BITSPERPEL|DM_DISPLAYFREQUENCY|DM_DISPLAYFIXEDOUTPUT; best.dmDisplayFixedOutput=1; // DMDFO_STRETCH
        int r=ChangeDisplaySettingsEx(dev,ref best,IntPtr.Zero,CDS_TEST,IntPtr.Zero);
        if(r!=0) { best.dmFields &= ~DM_DISPLAYFIXEDOUTPUT; r=ChangeDisplaySettingsEx(dev,ref best,IntPtr.Zero,CDS_TEST,IntPtr.Zero); }
        if(r!=0) throw new Exception("The video driver rejected 1440×1080 (code " + r + ").");
        return best;
    }
    void StartClick(object sender, EventArgs e) {
        if(active) return;
        try {
            if(File.Exists(Recovery)) throw new Exception("Restore the previously saved display settings first.");
            if(!File.Exists(path.Text) || !(path.Text.EndsWith(".exe",StringComparison.OrdinalIgnoreCase) || path.Text.EndsWith(".url",StringComparison.OrdinalIgnoreCase))) throw new Exception("Select an existing game or launcher .exe, or a Steam .url shortcut.");
            if(String.IsNullOrWhiteSpace(names.Text)) throw new Exception("Enter a game process name.");
            device=PrimaryDevice(); original=Current(device); DEVMODE target=FindMode(device,original);
            Directory.CreateDirectory(Dir); File.WriteAllLines(Config,new string[]{path.Text,names.Text});
            SaveRecovery(device,original);
            int r=ChangeDisplaySettingsEx(device,ref target,IntPtr.Zero,0,IntPtr.Zero);
            if(r!=DISP_CHANGE_SUCCESSFUL) { File.Delete(Recovery); throw new Exception("Could not change the resolution (code " + r + ")."); }
            active=true;
            try { ProcessStartInfo info=new ProcessStartInfo(path.Text); info.WorkingDirectory=Path.GetDirectoryName(path.Text); info.UseShellExecute=true; Process.Start(info); }
            catch { try { RestoreSaved(); active=false; } catch {} throw; }
            seen=false; lastSeen=DateTime.Now; start.Enabled=false; path.Enabled=false; names.Enabled=false; browse.Enabled=false; timer.Start();
            status.Text="1440×1080 is active. Waiting for the game; keep this window open.";
        } catch(Exception ex) { MessageBox.Show(ex.Message,"Arena 4:3",MessageBoxButtons.OK,MessageBoxIcon.Error); }
    }
    bool GameRunning() {
        foreach(string raw in names.Text.Split(new char[]{',',';'},StringSplitOptions.RemoveEmptyEntries)) {
            string n=raw.Trim(); if(n.EndsWith(".exe",StringComparison.OrdinalIgnoreCase)) n=n.Substring(0,n.Length-4); if(n.Length==0) continue;
            Process[] ps=Process.GetProcessesByName(n); bool found=ps.Length>0; foreach(Process p in ps) p.Dispose(); if(found) return true;
        } return false;
    }
    void Tick(object sender, EventArgs e) {
        try {
            if(GameRunning()) { seen=true; lastSeen=DateTime.Now; status.Text="Game detected. The display mode also depends on the game and driver."; }
            else if(seen && (DateTime.Now-lastSeen).TotalSeconds>=15) { EndSession(); }
        } catch(Exception ex) { timer.Stop(); status.Text="Error: " + ex.Message + " Use Restore display."; }
    }
    void EndSession() {
        timer.Stop(); RestoreSaved(); active=false; start.Enabled=true; path.Enabled=true; names.Enabled=true; browse.Enabled=true; status.Text="Previous display mode restored.";
    }
    void RestoreClick(object sender, EventArgs e) { try { if(active) EndSession(); else { RestoreSaved(); status.Text="Previous display mode restored."; } } catch(Exception ex) { MessageBox.Show(ex.Message,"Arena 4:3",MessageBoxButtons.OK,MessageBoxIcon.Warning); } }
    void HandleFormClosing(object sender, FormClosingEventArgs e) {
        if(active) { try { EndSession(); } catch(Exception ex) { MessageBox.Show("Could not restore the display: " + ex.Message + "\nReopen the app and click Restore display."); } }
    }
    [STAThread] public static void Run() {
        bool created; using(Mutex mutex=new Mutex(true,"Local\\Arena43Launcher",out created)) {
            if(!created) { MessageBox.Show("The launcher is already running."); return; }
            Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false); Application.Run(new Arena43());
        }
    }
}
'@
Add-Type -TypeDefinition $source -ReferencedAssemblies System.Windows.Forms,System.Drawing
[Arena43]::Run()
