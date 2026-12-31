# Security

**You found a hole?** Please do not write about it in a public issue. Use "Report a vulnerability" on the
[Security page](https://github.com/AD2L7ER/panel/security) of this repository; only the publisher sees that. If the button is not
there, open an issue that only says that you have found something.

What protects what:

- **The hub** (the panel) runs as a user of its own, without root and closed in by systemd. It only writes its own two folders.
  Root never runs a file that the hub could replace.
- **Finding it:** the panel is behind a secret path, a customer's page behind a secret link. Whoever knows none of them gets the
  same bare 404 everywhere. A customer's link is a key: do not put it into logs or public places.
- **Connections to the hub:** TLS 1.3, and only with keys of 256 bits: AES-256-GCM or ChaCha20-Poly1305. Servers and the shop API
  need a hybrid post-quantum exchange: SecP384r1MLKEM1024, or one with ML-KEM-768 for programs that do not know it. Browsers,
  and the command that adds a server without SSH, use one of them when they can. Otherwise they get P-384 or, as the last
  choice, X25519.
- **Passwords** of accounts are stored with Argon2id (three passes over 64 MiB), tokens and API keys as SHA-256. Secrets that
  must be shown again are sealed with AES-256-GCM by a key that lies beside the database. Backups hold both and are encrypted
  with a password of their own.
  Only the lists with the links of customers who were created together lie on the server of the panel as plain text, for the
  owner to take away. Nobody but the panel and root can read them, and no backup has them.
- **API keys** never give more than the account that made them, and the panel asks for the password first.
- **Servers** know the hub by its identity (Ed25519 with ML-DSA-87) and the hub knows them by theirs. The SSH password is used once
  and not kept. Servers only get hashes of customers' passwords.
- **Real-time protection**, on servers where the owner has switched it on, is a filter for names and scans nothing. No name that
  a customer asks for is written down or sent to the panel. The server asks public name servers by TLS 1.3, with a hybrid
  post-quantum exchange if they have one, so that nobody on the way reads the questions. Private name servers are asked in the
  clear, and so are public ones while TLS does not work or has too much to do. Somebody on the way who blocks port 853 can
  force that; the log of the server says which way each public name server is asked. When the protection itself does not work,
  customers are online without it, and the panel says so.
- **IPv6** has no way out of the servers, so WireGuard, OpenVPN and OpenConnect lead it into the VPN, where it ends, and Cisco's
  own programs close it. It goes past L2TP, past WireGuard with a packet size (MTU) below 1280, and past OpenConnect with one
  below 1350, on a line with less than 1346 bytes, when it signs in under another name, or when the server has no IPv6. There
  sites may see the real address of a customer.
- **New versions** are signed with the publisher's key. Hub and servers refuse every other file.
- **Programs of others:** every version of the panel brings the newest OpenVPN, ocserv, strongSwan and `wg`, built from the sources
  of their authors, with a few small changes that [THIRD_PARTY_LICENSES.txt](THIRD_PARTY_LICENSES.txt) names. Their fixes come
  with new versions of the panel and not from Ubuntu or Debian, so keep the panel up to date. Only where you have a strongSwan
  tunnel of your own does L2TP use the strongSwan of the system.
- **Not post-quantum:** older browsers, Cisco (TLS 1.2; we know of no program of Cisco's with such an exchange), L2TP/IPsec
  (IKEv1), SSH to servers with an OpenSSH older than 9.9, and certificates, which no authority that browsers trust signs that way
  yet. Cisco and L2TP/IPsec also take AES-128 from programs that offer nothing better, such as Windows with L2TP.
