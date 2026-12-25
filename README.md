# Arena 4:3

[Русская версия](README.ru.md)

A Windows launcher that temporarily switches the primary display to 1440×1080, opens the game, its launcher, or a Steam `.url` shortcut, and restores the previous display mode after the game exits. It does not modify game files or inject into the game process.

## Requirements

- Windows 10 or 11, Windows PowerShell 5.1 and .NET Framework.
- A primary display and graphics driver that offer 1440×1080.
- The included `Arena43/Start.cmd` and `Arena43/Arena43.ps1` files kept together.

## Usage

1. Run `Arena43/Start.cmd`. It starts the script with an execution-policy bypass for that PowerShell process; it does not change the system policy.
2. Select the game executable, its official launcher, or a Steam shortcut such as `Arena Breakout Infinite.url`.
3. Enter the actual game process name from Task Manager, without `.exe`. Separate multiple names with commas. The prefilled names are guesses and may not match your installation. Use the game process, not a launcher that keeps running after the game closes.
4. Set the intended monitor as the primary display in Windows, then click **Запустить 1440×1080**. If Steam opens the game's launcher, start the game there within 15 minutes.
5. Select 1440×1080 in the game and leave the Arena 4:3 window open. The app restores the previous mode 15 seconds after the game process disappears. To restore it sooner, click **Восстановить экран** or close the app; the game will not be closed.

The app's interface is currently in Russian.

## Stretched 4:3 without black bars

The app asks the video driver for stretched output (`DMDFO_STRETCH`), but drivers and monitors may ignore this request. Windows does not guarantee stretched output on every configuration. If black bars remain, try setting NVIDIA Control Panel → **Adjust desktop size and position** → **Scaling** to **Full-screen** and **Perform scaling on** to **GPU**. If necessary, enable **Override the scaling mode set by games and programs** and apply the settings to the correct display. For monitor-side scaling, select Full/Wide in the monitor settings. Availability depends on the connection and driver. This app does not change NVIDIA settings or guarantee that bars will disappear.

If the driver does not list 1440×1080, the app reports the problem without changing the display. If supported by your hardware, add a custom resolution in NVIDIA Control Panel and retry. The app selects the available refresh rate closest to the current one.

## Limitations and recovery

- The launcher does not itself switch the desktop back when you Alt+Tab, but the game or driver can change display modes independently. Exclusive fullscreen may switch modes when minimized; try borderless mode with the desktop at 1440×1080. Windowed mode may not stretch.
- If no matching game process appears within 15 minutes, the display is restored. A restart of the game lasting longer than 15 seconds can also trigger restoration. Check the process names if detection fails.
- After a crash, reopen the app and click **Восстановить экран**. Recovery data is stored in `%LOCALAPPDATA%\Arena43`. You can also change the display mode manually in Windows settings.
- Only the primary monitor is supported. Avoid running multiple display-mode utilities simultaneously.
- The app uses standard Windows APIs, but compatibility with a particular system, driver, game, or anti-cheat is not guaranteed.
