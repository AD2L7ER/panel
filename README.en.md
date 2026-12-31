# AD2L7ER

[فارسی](README.md)

A panel to sell and manage VPN on several servers, with four protocols: OpenVPN, WireGuard, L2TP/IPsec and Cisco. Every customer gets one link, and everything is behind it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-en-dark.png">
  <img src="docs/images/panel-en-light.png" alt="The home page of the panel, with made-up servers and customers">
</picture>

## What it does

- **One subscription for everything:** data, time and number of devices count for all four protocols and all servers together. When the data or the time runs out, everything stops at once.
- **A new server in about a minute:** enter the IP, the SSH port and the password, and the panel installs all four services. The password is not kept, and SSH is not needed again.
- **Two names for every server:** one with a flag for the panel and the customer's page, and one that the file gets in WireGuard and OpenVPN.
- **Tunnel and direct:** every server can have two addresses for customers, one through a tunnel and one that leads straight to it. Customers find both behind the same link, each with a name of its own.
- **Real-time protection:** with one tick for each server, dangerous sites, ads and trackers do not open, with nothing to install on the phone. Only L2TP stays off on such a server.
- **If the hub (the panel itself) is away:** the servers go on with the data and time they were given last. Usage is neither lost nor counted twice.
- **Resellers:** with a panel address, quota, credit and API key of their own.
- **Shop:** your website creates and renews customers and reads their usage through one API.
- **Recent versions:** every version of the panel brings the newest OpenVPN, Cisco server, IPsec and WireGuard tool. So they are the same on every server, whatever version of Ubuntu or Debian it has.
- **Backups:** encrypted and automatic, on the server and in Telegram.
- **Persian and English,** light and dark, from phone to desktop.

## What you need

A server with root access and at least 1 GB of memory, with Ubuntu 22.04, 24.04 or 26.04, or Debian 12 or 13. A virtual server has to be of the kind KVM. TCP ports 80 and 443 must be open. The same server can be the hub (the panel itself) and a server for customers. The ports of the services are 1194 UDP and TCP (OpenVPN), 51820 UDP (WireGuard), 500 and 4500 UDP (L2TP/IPsec) and 4443 TCP and UDP (Cisco).

There is a program for ARM servers as well, but the panel has not been tried on a real one yet.

## Installation

Run this on the server. If you are not signed in as root, it is the same: do not put `sudo` in front, it asks for the password itself:

```bash
bash <(curl -fsSL https://github.com/AD2L7ER/panel/releases/latest/download/install.sh)
```

In less than a minute it shows the address of the panel (`Panel`) and a code (`Code for the owner's account`). Open the address in a browser, enter the code, and choose your name and password.

If the browser shows a security warning, wait a minute and open it again: the panel is still getting its certificate. If the warning stays, TCP port 80 is probably closed from outside.

You can add to the end of the command:

| Write | For |
|---|---|
| `-domain panel.example.com` | the panel at a domain that already leads to this server. The end still shows the address with the IP; a little later `ad2l7er link` shows the one with the domain, too |
| `-port 8443` | another port instead of 443 |

If it did not work:

| Message | What to do |
|---|---|
| `curl: command not found` | run `apt update && apt install -y curl`, then the same command again |
| `another program uses port 80` | certificates need this port, and it cannot be changed: stop the program that has it, usually nginx or apache2 |
| `another program uses port 443` | another program has this port: stop it, or give another port |
| `the download broke off` | the server lost its connection: run it again |

**A server that cannot reach GitHub:** get `ad2l7er-linux-amd64` from the [newest release](https://github.com/AD2L7ER/panel/releases/latest) (`ad2l7er-linux-arm64` for ARM servers), put it on the server, and run in the same folder:

```bash
chmod +x ad2l7er-linux-amd64
./ad2l7er-linux-amd64 install
```

## After the installation

1. Under "Servers", choose "Add server". The same server can be added, too. If a server does not accept the password, choose "Key" or "One command".
2. Under "Home", choose "New customer" and send the link to your customer. The page behind it has the files, the QR code, the passwords, the usage and the time that is left.
3. Under "Settings", "Backups", choose a password and keep it somewhere outside the server. From then on a backup is made every day.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/customer-en-dark.png">
    <img src="docs/images/customer-en-light.png" width="260" alt="The page of a customer on a phone">
  </picture>
</p>

## On the hub's server

These commands need root as well:

| Command | What it does |
|---|---|
| `ad2l7er link` | shows the address of the panel |
| `ad2l7er password` | a new password for the owner of the panel, if it is forgotten |
| `ad2l7er version` | the version that is installed |
| `ad2l7er uninstall` | removes the hub with all its data; it asks first |
| `systemctl status ad2l7er` | whether it is running |
| `journalctl -u ad2l7er -n 50` | the last messages, when something is wrong |

## Updates

In the panel, under "Settings", "Updates". A new version shows itself there within two minutes, with a button that installs it, and a dot beside "Settings" tells you. You can also let the panel install new versions every night. Customers, servers and settings stay, and the panel updates the other servers by itself. If a new version does not work, the former one comes back by itself.

If the panel does not open, run the installation command again.

## Guides

- [Guide for the owner of a panel](docs/guide.fa.md): ports, servers, customers, backups, updates and problems (Persian)
- [Shop API](docs/shop-api.md): for whoever makes your website
- [Security](SECURITY.md): what protects what, and what to do if you found a hole

You found a fault? Write it under [Issues](https://github.com/AD2L7ER/panel/issues). Leave out the address of your panel, passwords and customers' links: everybody can read it.

## Licence

Using it is free: you may install it on any number of servers and serve your own customers and resellers with it, also for money. Selling or publishing the program itself, changing it, or deriving its source code needs the written permission of its owner: [LICENSE](LICENSE). The source code is not published. A later version may ask for a licence key for single features, new or old ones; what you may do with the version you have stays as it is. All rights reserved by AD2L7ER.

Programs and libraries of others, such as OpenVPN and strongSwan, have licences of their own. [THIRD_PARTY_LICENSES.txt](THIRD_PARTY_LICENSES.txt) lists them, with the licences and where their sources are. The names and logos of OpenVPN, WireGuard and Cisco belong to their owners, and this project is not affiliated with them.
