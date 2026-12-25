# Arena 4:3

[Русский](README.ru.md)

Windows launcher for Arena Breakout Infinite: switches the primary display to 1440×1080 and restores it after the game exits.

## Usage

1. Run `Arena43/Start.cmd` on Windows 10/11.
2. Select the game executable or its Steam `.url` shortcut. Check the game process name in Task Manager and enter it in the app.
3. Click **Launch 1440×1080**, start the game, and keep the app open. Select 1440×1080 in the game.

The app waits indefinitely for the game to start. After a crash, reopen the app and click **Restore display**. The launcher does not itself switch back on Alt+Tab, but the game or driver may change the display mode independently.

## Stretching

The driver may ignore the stretch request. If you see black bars, try NVIDIA Control Panel → **Adjust desktop size and position** → **Full-screen**, scaling on **GPU**. The driver must support 1440×1080; stretching and game compatibility are not guaranteed.
