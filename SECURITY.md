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
  need the hybrid post-quantum exchange X25519MLKEM768. Browsers, and the command that adds a server without SSH, use it when they
  can and otherwise get in with X25519.
- **Passwords** of accounts are stored with Argon2id, tokens and API keys as SHA-256. Secrets that must be shown again are sealed
  with AES-256-GCM by a key that lies beside the database. Backups hold both and are encrypted with a password of their own.
- **API keys** never give more than the account that made them, and the panel asks for the password first.
- **Servers** know the hub by its identity (Ed25519 with ML-DSA-87) and the hub knows them by theirs. The SSH password is used once
  and not kept. Servers only get hashes of customers' passwords.
- **New versions** are signed with the publisher's key. Hub and servers refuse every other file.
- **Programs of others:** every version of the panel brings the newest OpenVPN, ocserv, strongSwan and `wg`, built from the sources
  of their authors. Their fixes come with new versions of the panel and not from Ubuntu or Debian, so keep the panel up to date. Only where
  you have a strongSwan tunnel of your own does L2TP use the strongSwan of the system.
- **Not post-quantum:** Cisco (TLS 1.2, because some of its programs get TLS 1.3 wrong), L2TP/IPsec (IKEv1), and SSH to servers
  with an OpenSSH older than 9.9. Cisco and L2TP/IPsec also take AES-128 from programs that offer nothing better, such as
  Windows with L2TP.
