# AetherPanel All-in-One Installer

Run the installer on a Linux server:

```bash
bash install.sh
```

The menu provides:

1. Install AetherPanel
2. Install Nodes
3. Install Homepage from `homepage.zip`
4. Install Paymenter from `paymenter.zip`
0. Exit

Panel and Node installers are downloaded from the official repositories. Homepage and Paymenter installers download the project ZIP and matching setup script, validate the archive contents, then run the installer with the extracted source directory.

URLs can be overridden if needed:

```bash
PANEL_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/panel/main/installer.sh" \
DAEMON_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/daemon/main/installer.sh" \
HOMEPAGE_ARCHIVE_URL="https://raw.githubusercontent.com/aetherpanelofficial/homepage/main/homepage.zip" \
HOMEPAGE_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/homepage/main/install.sh" \
PAYMENTER_ARCHIVE_URL="https://raw.githubusercontent.com/aetherpanelofficial/billing/main/paymenter.zip" \
PAYMENTER_INSTALLER_URL="https://raw.githubusercontent.com/aetherpanelofficial/billing/main/install.sh" \
bash install.sh
```

Install in this order: Panel, Nodes, Homepage, then Paymenter. Homepage and Billing options expect the ZIPs and installer scripts to be uploaded at those repository paths.
