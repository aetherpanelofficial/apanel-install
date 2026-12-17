# AetherPanel All-in-One Installer

Run the installer on a Linux server:

```bash
bash install.sh
```

The menu provides:

1. Install AetherPanel
2. Install Nodes
0. Exit

The selected upstream installer is downloaded from the official AetherPanel repositories at runtime.

The upstream repository URLs and branches can be overridden if needed:

```bash
PANEL_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/panel/main/installer.sh" \
DAEMON_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/daemon/main/installer.sh" \
bash install.sh
```
