# Shop API, version 1

The contract between the hub and an online shop. The shop sells; the hub creates
subscriptions, runs the nodes and counts traffic.

**Status: complete, and tested with simulated servers and with real devices on a real
server.**

## Basics

- Base address: `https://<hub>/api/shop/v1`. JSON in UTF-8, both ways.
- Every request carries `Authorization: Bearer <token>`. Without a valid token the hub does
  not say that there is an API. So a `404` without JSON means that the address or the token
  is wrong.
- Sizes are whole numbers of bytes. Times are RFC 3339 in UTC. Ids are strings such as
  `"123"`; do not calculate with them.
- The hub accepts only TLS 1.3 with a post-quantum key exchange on this API: X25519MLKEM768,
  SecP384r1MLKEM1024 or SecP256r1MLKEM768. An older TLS cannot connect at all, and another key
  exchange gets `403 post_quantum_required`. Go 1.24 and later offers the right one without any
  setting. The cipher is AES-256-GCM or ChaCha20-Poly1305, which every usual client offers.
- The hub's address is a domain with a publicly trusted certificate. It must be one for the
  panel: at a domain that is only for the links of customers there is no API.
- `http://` never works. A valid token gets `403 https_required` there. It has then crossed
  the internet without encryption, so replace it.
- `null` means unlimited wherever a data size, a number of days or a number of devices
  is expected.
- Answers normally take well under 2 seconds. Only a delete and adding a node wait, and never
  more than 5, so a client timeout of 10 seconds is enough.
- Unknown request fields and unknown names in the query string are refused. Ignore unknown
  response fields: new ones may be added within version 1.
- Each client may send 50 requests a second, and 200 at once after a pause. Beyond that the
  answer is `429 rate_limited`.

| Value | Allowed |
|---|---|
| `data_bytes` | 1 to 2^60 |
| `days` | 1 to 3,650 |
| `devices` | 1 to 100 |
| `label` | up to 2,000 characters |
| a request | up to 1 MiB |

### Tokens

A token belongs to one API client. A client can see and change only the
subscriptions it created. Tokens have an optional expiry, and a client may hold
two at once so that one can be replaced without downtime. The hub stores only a
hash. When the owner's username or password is changed in the panel, all tokens
of the owner are revoked.

| Scope | Allows |
|---|---|
| `subscriptions:read` | reading subscriptions and usage. `link` stays empty, because the page behind it shows all passwords, unless the token has `subscriptions:write` too |
| `subscriptions:write` | creating, changing and deleting them |
| `nodes:read` | reading nodes, groups and their status |
| `nodes:write` | renaming, grouping, switching off and removing nodes; managing groups |
| `nodes:install` | adding a server with its SSH details |

A normal shop needs the first three. Give the last two only to the token behind
the page of your website where servers are added.

### The token of a reseller

The owner of the hub and every reseller make their own tokens in the panel, under Settings, API
keys. The panel shows the base address with a new token. A reseller's shop uses the API like any
other, but:

- Its token has the first three scopes at most. Managing nodes belongs to the owner and gets `403`.
- It finds and sells only the nodes, groups and protocols that the owner allows the reseller. Others
  are refused with `422 unknown` and `422 not_allowed`. Unless all four protocols are allowed, every
  order has to contain `protocols`.
- When the owner takes a group away from the reseller, subscriptions with this group keep those of its
  nodes that the reseller may still sell. `nodes` then has them one by one in `node_ids`.
- Sales count against the reseller's limits and credit, as in the panel. What goes beyond them gets
  `409` with `credit_too_low` or a code that begins with `reseller_`; `quota_required` means that
  this reseller cannot sell unlimited data. Requests that are refused or repeated cost nothing.
- A reseller who pays for the data that is sold also pays for the little that customers use beyond
  their quota before the nodes hear of the end. The credit may go below zero by that; then nothing
  can be sold until there is credit again.
- `disabled_by` is `owner` also when the reseller has switched a subscription off in the panel.
- When a reseller who pays for used data has no credit left, the hub cuts off all customers. What was
  `waiting` or `active` is then `disabled` by the `owner` until there is credit again, but never
  `final`. `/usage/changes` tells both.
- While the reseller's time is over, the hub does not know the token (`404` without JSON). It is
  revoked for good when the owner disables the reseller, and when the reseller's username or password
  changes.
- A subscription that the owner gives to somebody else is gone for the token: `404`, also when its
  order is repeated.
- A reseller's own domain accepts only tokens of this reseller.

### Repeating a request

Creating a subscription, changing one and adding a node carry an id chosen by the shop, so a
request can be sent again after a timeout or a 5xx answer without risk:

- same id, same content: nothing happens twice; the answer is the subscription, or the
  installation of the node, as it is now, with `"replayed": true`;
- same id, different content: `409 id_reused`, and nothing changes.

This also holds for two identical requests at the same moment. Ids are 1 to 100 characters
from `A-Z a-z 0-9 . _ : -` and never expire, not even when the subscription is closed or the
node removed. A refused request does not use its id up. Each client has ids of its own.

So `id_reused` means that the first request **was carried out**; never treat such an order as
failed. It comes when a request is built anew from a plan that has changed since. Therefore
store the request itself with the order and send exactly that again. After an `id_reused` read
what exists, for an order with `GET /subscriptions?order_id=...`.

A delete needs no id, because deleting twice changes nothing.

## Health

`GET /health` (any valid token)

```json
{"status": "ok", "version": "2.0.0", "time": "2026-12-22T20:00:00Z",
 "client": "shop", "nodes": {"online": 3, "total": 3}}
```

`nodes` counts those that are switched on.

## Subscriptions

### The subscription object

```json
{
  "id": "123",
  "order_id": "order-104233",
  "username": "u7k2mfq3xa",
  "status": "active",
  "disabled_by": null,
  "link": "https://sub.example.com/s/<secret>",
  "data": {"limit_bytes": 53687091200, "used_bytes": 1073741824, "remaining_bytes": 52613349376},
  "time": {"start": "first_use", "days": 30, "started_at": "2026-12-20T08:11:00Z", "expires_at": "2027-01-19T08:11:00Z"},
  "devices": 2,
  "nodes": {"node_ids": [], "group_ids": ["4"]},
  "protocols": ["openvpn", "wireguard", "l2tp", "cisco"],
  "label": "50 GB, 30 days",
  "as_of": "2026-12-22T19:59:52Z",
  "final": false,
  "waiting_for_nodes": [],
  "created_at": "2026-12-20T08:02:10Z",
  "closed_at": null
}
```

| `status` | Meaning |
|---|---|
| `waiting` | sold, clock not started because nobody has connected yet (`first_use` only) |
| `active` | usable |
| `disabled` | switched off; `disabled_by` is `client` (the shop) or `owner` |
| `used_up` | the data quota is finished |
| `expired` | the time is over |
| `closing` | deleted; waiting for the last usage report of some nodes |
| `closed` | deleted; usage is final |

- One quota and one expiry cover all four protocols on all nodes.
- `link` is the customer's page. It changes with `replace_link`, but also without the shop: when
  the owner replaces it or chooses another domain for the links. The old one may stop working
  then, and `/usage/changes` does not tell. So read the subscription when you show the link,
  instead of storing it.
- `devices` counts for all protocols together. WireGuard needs a file for every device and has at
  most 8 for a subscription; further devices connect with another protocol.
- `username` is made by the hub. The owner's panel shows it, and customers sign in with it for L2TP
  and Cisco.
- `as_of` is the time of the newest usage report included in `data`, or `null` before the
  first one.
- `time.days` is the length that was sold first or with the last `renew`. While the clock waits
  for the first use, it also has what `add_days` and `carry_over` add; later these only move
  `expires_at`. That is what counts: `null` means that the time is unlimited or, with the
  status `waiting`, that the clock has not started.
- `used_bytes` can end above `limit_bytes`: normally slightly, but every node that has lost its
  connection to the hub allows all that was left when it last heard from it. `remaining_bytes`
  is never below 0.
- `final` is `true` once the subscription is off and no node can add usage any more. After a
  `disable` or a delete, every node that has heard of the subscription has to confirm it. Until
  then `waiting_for_nodes` lists the nodes that have not. A node that the owner removes has one
  minute left to do so.
- The hub never removes a finished or closed subscription. The owner can take a closed one
  back out of the archive; it is then `disabled` by the `owner`.

### Create

`POST /subscriptions` (`subscriptions:write`), keyed by `order_id`

```json
{
  "order_id": "order-104233",
  "data_bytes": 53687091200,
  "days": 30,
  "start": "first_use",
  "devices": 2,
  "nodes": {"node_ids": [], "group_ids": ["4"]},
  "protocols": ["openvpn", "wireguard", "l2tp", "cisco"],
  "label": "50 GB, 30 days"
}
```

- `start` is `now` or `first_use`.
- `data_bytes`, `days` and `devices` may be `null` for unlimited, but must be present.
- `nodes` needs at least one node or group. Together they must contain a node that is switched
  on, that customers can see (`visible`) and that has one of the chosen protocols switched on.
  Otherwise the answer is `422 no_nodes`: nobody shall pay for what cannot be used.
- `protocols` may be left out; the default is all four, without one for which the hub needs a licence that it does not have.
- `label` is optional and appears as the note in the owner's panel, where the owner can
  change it. Do not send personal data.
- The answer is `201` with the subscription object, `link` included, plus `replayed`. It is
  also `201` when the request is repeated.

Creation never waits for a node. An offline node receives the subscription when it
reconnects, so a broken node does not stop sales.

**Nodes per plan.** The shop stores the chosen groups or nodes on its own plan and
sends them with each order. Groups are live: adding a node to a group gives it to
every subscription that uses the group.

### Read

- `GET /subscriptions/{id}`
- `GET /subscriptions?order_id=order-104233`
- `GET /subscriptions?status=active&after=<id>&limit=500` lists them, at most 1,000 a page.

The last two answer `{"items": [...], "more": true}`, sorted by id. For the next page send the
last id as `after`. An unknown `order_id` gives an empty list, an empty one is refused.

### Usage of many subscriptions

`GET /usage/changes?cursor=<cursor>&limit=5000` returns only what changed since the
cursor. This is the right call for a regular sync, for example once a minute. Start without
a cursor.

```json
{
  "items": [
    {"id": "123", "status": "active", "used_bytes": 1073741824,
     "remaining_bytes": 52613349376, "expires_at": "2027-01-19T08:11:00Z", "as_of": "2026-12-22T19:59:52Z",
     "final": false, "disabled_by": null}
  ],
  "cursor": "9913.0.9912.0.5c0de1f2a3b4c5d6",
  "more": false
}
```

1. Store the values of every item over the old ones, then store the cursor.
2. While `more` is `true`, call again at once with the new cursor. Otherwise wait for the
   next sync. 5,000 items are the most, and what comes if `limit` is left out.

- Everything that changed is included: usage, changes by the shop or the owner, and disabled,
  finished and closed subscriptions. So the final usage of a mass cancellation arrives here
  too.
- **Final usage.** A subscription that is off but not yet `final` comes again in every sync
  until it is, even if nothing else about it changes. Other subscriptions that are off may
  come again with it. If a node stays away for days this lasts as long, or until one minute
  after the owner has removed the node. Those that are off only because of the reseller come
  once when that begins and once when it ends.
- Reaching `expires_at` is not a change, because the shop knows that time already.
- A cursor that is minutes or days old still works: the shop only gets more rows, each with
  its current values.
- A cursor the hub does not know, for example after the hub was restored from a backup, gets
  `410 cursor_expired`; see below, then start again without a cursor.

**After a restored backup** the hub has forgotten everything that came after that backup: orders,
renewals and other operations, and deletes. Its values are older than those of the shop then. So
before the shop stores them, it sends all requests since the time of the backup again, in the
order in which they were made and with the ids of that time. The owner knows when the backup was
made; beginning earlier does no harm, because the hub does nothing twice. An order that it has to
create anew gets a new `id` and a new `link`; send its operations, or its delete, to that `id`.

`POST /usage/query` (`subscriptions:read`) with `{"ids": ["123"]}` returns the same rows in
`items` for up to 5,000 chosen subscriptions, plus `missing` for ids the client does not own.

### Change

`POST /subscriptions/{id}/operations` (`subscriptions:write`), keyed by `operation_id`

```json
{"operation_id": "invoice-88121", "type": "add_data", "data_bytes": 10737418240}
```

| `type` | Fields | Effect |
|---|---|---|
| `renew` | `data_bytes`, `days`, `carry_over` | starts a new period now with zero usage; unused data and time are lost. `carry_over: true` adds them instead. The link and credentials stay the same |
| `add_data` | `data_bytes` | raises the quota; a `used_up` subscription works again |
| `add_days` | `days` | moves the expiry later; an `expired` subscription works again, counted from now |
| `disable` | none | closes open connections at once and blocks new ones. The answer has `final` and `waiting_for_nodes`, as for a delete |
| `enable` | none | undoes the shop's own `disable` |
| `replace_link` | none | new link and new credentials for all protocols; the old link and old configs stop working |
| `set_devices` | `devices` | changes how many devices may connect at once |
| `set_nodes` | `nodes` | replaces the chosen nodes and groups |

All fields of a type are required, except `carry_over`; fields of other types are refused.
`null` for unlimited is possible in `renew` and `set_devices`. The answer is the updated
subscription object plus `operation_id` and `replayed`.

- `renew`, `add_data`, `add_days` and `set_nodes` are refused with `422 no_nodes` if the
  subscription would have nothing that works, as for an order. Choose other nodes with
  `set_nodes` first, or send the same request again when the owner has switched a node on.
- A finished subscription needs no separate `enable`. If both its data and its time have
  run out, it needs a `renew`, or `add_data` and `add_days` together.
- The customer gets all the data that is sold. What was used beyond the old quota is not
  taken off, neither with `add_data` nor with `carry_over`. Only what a node reports after the
  sale still counts: the last seconds before it, or more from a node that had no connection to the
  hub. After a `renew` without `carry_over` what such a node reports late does not count: it belongs
  to the period before.
- What is unlimited stays unlimited with `add_data`, `add_days` and `carry_over`. Only a
  `renew` without `carry_over` can limit it.
- While the clock waits for the first use, `add_days` and `carry_over` only make the period
  longer. A `renew` without `carry_over` starts the clock.
- A subscription the shop disabled stays disabled until `enable`, also when it is renewed.
- `enable`, `renew`, `add_data` and `add_days` are refused with `409 disabled_by_owner`
  when the owner switched the subscription off by hand.
- A closed subscription refuses every operation with `409 closed`.

**Cancelling in two steps.** Send `disable`. When `final` is `true`, calculate the refund
from `data` and show it to the customer. Then delete, or send `enable` if the customer
changes their mind.

### Delete and final usage

`DELETE /subscriptions/{id}?wait=5` (`subscriptions:write`) cuts the customer off and collects
the last usage from every node. `wait` is how many seconds to wait for them: 0 to 5, and 5 if
left out. For a mass cancellation use `wait=0` and read the results from `/usage/changes`.

The answer is the subscription object. With status `200` it contains:

```json
{"id": "123", "status": "closed", "final": true, "waiting_for_nodes": [],
 "data": {"limit_bytes": 53687091200, "used_bytes": 1610612736, "remaining_bytes": 52076478464},
 "closed_at": "2026-12-22T20:01:03Z"}
```

If a node has not answered in time, the answer is `202` with `"status": "closing"`,
`"final": false` and the nodes in `waiting_for_nodes`. Usage can still rise a little then;
read the subscription again until `final` is `true` before calculating a refund. Deleting
twice returns the same result. A closed subscription stays readable. If a node is lost for
good, the owner removes it in the hub, and one minute later the usage is final without it.
Should that node come back all the same, what it still reports is added even then.

## Nodes and groups

`GET /nodes` answers `{"items": [...]}`, `GET /nodes/{id}` one node (`nodes:read`)

```json
{
  "id": "7",
  "name": "Germany 1",
  "status": "online",
  "enabled": true,
  "visible": true,
  "address": "203.0.113.10",
  "customer": {"address": "de1.example.com", "ports": {"udp/1194": 443}},
  "ports": {
    "openvpn": [{"transport": "udp", "port": 1194}, {"transport": "tcp", "port": 1194}],
    "wireguard": [{"transport": "udp", "port": 51820}],
    "l2tp": [],
    "cisco": [{"transport": "tcp", "port": 4443}, {"transport": "udp", "port": 4443}]
  },
  "group_ids": ["4"],
  "protocols": {"openvpn": "running", "wireguard": "running", "l2tp": "running", "cisco": "failed"},
  "sessions": 412,
  "load": {"cpu_percent": 18, "memory_percent": 41, "disk_percent": 22, "receive_bps": 410000000, "send_bps": 395000000},
  "agent_version": "2.0.0",
  "last_seen_at": "2026-12-22T19:59:55Z",
  "problem": "cisco: tcp/4443 is used by another program of this server"
}
```

- `name` is what people read: the owner in the panel and customers on their page. The VPN programs
  show another, shorter name with only plain letters. The hub makes it from this one unless the owner
  has set it in the panel.
- `status` is `installing`, `online`, `offline` or `disabled`. It is `installing` until the
  node has connected for the first time, also when the installation failed. When a node is
  offline, `load` is `null` and its running protocols are `unknown`.
- A protocol is `running`, `stopped`, `failed`, `installing`, `absent` or `unknown`. `problem`
  says what is wrong with them or with the server as a whole, or is `null`. A protocol with a
  problem may still run, for example when another program has one of its ports.
- `visible` is `false` while the owner hides the node from the pages of customers. Those who are
  connected go on, but it does not count as a node that can be sold.
- For a reseller's client `address` and `agent_version` are always empty and `load` is `null`.
  `ports` and `protocols` then have only what the reseller may sell, and `problem` only codes.
- `customer.address` is the tunnel through which customers enter. It is separate from the server's
  own `address`. `null` means that there is none: customers connect to the server itself, at
  `address` or at a direct address that the owner has set in the panel. This API neither shows nor
  changes the direct one. A tunnel that is blocked can move at any time: send its new address. If
  it is an IP, customers take their files again, because the former one is in them. If it is a
  domain, let that lead to the new IP instead, and nothing has to be sent here.
- A node with a tunnel and a direct address gives every customer two connections, on the same page
  behind the same `link`. Nothing changes for the shop: it stays one node, and data, time and
  devices count for both together. `null` for `customer.address` then takes away only the tunnel.
- `ports` is where the server listens, at most eight for a protocol. Customers' files begin with
  the first. `customer.ports` is for tunnels that use other ports: `{"udp/1194": 443}` tells
  customers to use 443 instead of the server's UDP port 1194, and `{"udp/1194": 0}` that the
  tunnel does not lead there, so that nobody gets a file with this port. L2TP ports are fixed by
  the protocol; with 0 for `udp/500` or `udp/4500` customers do not see L2TP.

| Request | Scope | Effect |
|---|---|---|
| `POST /nodes` | `nodes:install` | installs our agent on a server, see below |
| `GET /nodes/{id}/install` | `nodes:read` | progress and, if it failed, the reason, see below |
| `PATCH /nodes/{id}` | `nodes:write` | changes those of `name`, `enabled`, `customer.address`, `customer.ports` and `group_ids` that it contains; answers with the node |
| `DELETE /nodes/{id}` | `nodes:write` | cuts its customers off, collects the last usage and removes the node, or ends its installation; answers `{}` at once |
| `GET /node-groups` | `nodes:read` | `{"items": [...]}`, groups with their nodes and how many are online |
| `POST /node-groups` | `nodes:write` | creates a group from `name` and `node_ids`; answers `201` with the group |
| `PUT /node-groups/{id}` | `nodes:write` | replaces `name` and `node_ids` of a group, both are required; answers with the group |
| `DELETE /node-groups/{id}` | `nodes:write` | removes a group, also from the subscriptions that use it; answers `{}` |

Except for `POST /nodes`, these requests carry no id of their own. Repeating a `PATCH` or `PUT`
changes nothing more, a second `POST` of a group is refused because its name is `taken`, and a
second `DELETE` gives `404`.

A group in `GET /node-groups`:

```json
{"id": "4", "name": "Europe", "node_ids": ["7"], "nodes_online": 1}
```

### Add a node

`POST /nodes` (`nodes:install`), keyed by `request_id`

```json
{
  "request_id": "add-de1-1",
  "name": "Germany 1",
  "ssh": {"address": "203.0.113.10", "port": 22, "username": "root", "password": "<typed by the owner>"},
  "customer": {"address": "de1.example.com"},
  "group_ids": ["4"]
}
```

- `customer` and `group_ids` may be left out. `username` is `root` or a user who may use `sudo`.
- The hub waits up to 5 seconds for the server's SSH. If it does not answer, the request is
  refused with `422 ssh_unreachable`. Otherwise the answer is `202`, and the hub installs our
  agent and all four protocols, on the owner's usual ports, without waiting for the shop. A
  protocol for which the hub needs a licence that it does not have is left out.
- The password is used for this one installation, is held only in memory and is never stored,
  logged or returned. The shop must not store it either. After the installation the hub no
  longer needs SSH.
- So the password does not count when a request is repeated, and may be left out then. If the
  first request did not arrive, that gives `422 required` for `ssh.password`, and the owner has
  to type it again.
- `ssh.host_key` may hold the fingerprint of the server's Ed25519 key: `SHA256:` and 43
  characters. On the server `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` prints it. The
  hub then sends the password to no other server. It also answers `202` without waiting for
  SSH, and if the server does not answer, the installation fails with `ssh_unreachable`.
  Without `ssh.host_key` the hub trusts the key that the server shows first. The answer says in
  `host_key` which key counts.

The answer, and that of `GET /nodes/{id}/install` without `replayed`, is the newest
installation of the node:

```json
{
  "node_id": "7",
  "status": "failed",
  "step": "connect",
  "protocols": {"openvpn": "waiting", "wireguard": "waiting", "l2tp": "waiting", "cisco": "waiting"},
  "problem": {"code": "ssh_wrong_login", "message": "The server refused this user name with this password or key. ..."},
  "host_key": "SHA256:czAIcfRMFo58lJ3ix1DmDCybuP9TABfFomcjTpy0244",
  "log": [{"at": "2026-12-22T20:00:00Z", "text": "Connecting to 203.0.113.10, port 22, as root"}],
  "started_at": "2026-12-22T20:00:00Z",
  "updated_at": "2026-12-22T20:00:02Z",
  "replayed": false
}
```

| `status` | Meaning |
|---|---|
| `running` | goes on; ask again after a few seconds |
| `done` | the node is connected and all its protocols run |
| `failed` | `step` says where and `problem` why |
| `interrupted` | the hub was restarted meanwhile and has forgotten the password |
| `cancelling`, `cancelled` | the node was removed, or the owner ended the installation in the panel |

- The steps are `connect` (signing in), `agent` (sending and starting our agent), `link` (the
  agent connects to the hub) and `services`. A protocol is `waiting`, `installing`, `running` or
  `failed`.
- `problem` is `null` unless the installation failed. Its `message` and the `log` are in English
  and meant for the owner.
- Codes of `problem` are, among others, `ssh_wrong_login`, `ssh_key_needed` (the server takes no
  passwords), `not_root`, `password_expired`, `os_unsupported`, `disk_full`, `clock_wrong`,
  `other_vpn` (another VPN runs there), `server_in_use` (it still belongs to another node),
  `hub_unreachable`, `not_connected`, `port_in_use` and `too_slow`. More may be added.
- After `failed` or `interrupted` the owner can go on in the hub's panel. Or the shop removes
  the node with `DELETE /nodes/{id}` and adds it again with a new `request_id`. If our agent
  was already connected, it needs about a minute to remove itself.
- When `step` is `services`, our agent is already installed and some protocols may work. So look
  at `GET /nodes/{id}` before you remove such a node.

## Errors

```json
{"error": {"code": "required", "field": "data_bytes"}}
```

`field` names the field of the request that is wrong, if it is a single one, such as `days` or
`nodes.node_ids`. `message` is
sometimes there and helps programmers; do not show it to customers. `internal` comes with a
`reference` of eight digits: write it down, the owner finds the cause under it in the hub's log.

| HTTP | `code` | Send again? |
|---|---|---|
| 400 | `invalid_request`: no valid JSON, a wrong type or an unknown field | no; see `field` or `message` |
| 402 | only for changes: `license_required` if the hub needs a licence that it does not have, with a `field` if that is only for a part, such as `cisco` or `server_groups`; `license_limit` if its licence allows no more subscriptions or nodes | when the owner has renewed it |
| 403 | `scope_missing`, `post_quantum_required`, `https_required`; `forbidden` or `scope_missing` when a reseller's client wants to manage nodes or to see an installation | no |
| 404 | `not_found` (also for another client's subscription) | no |
| 404 | no JSON: the address is wrong, or the token is missing, unknown, expired or revoked | after correcting it, with the same id |
| 409 | `id_reused`: the first request with this id was carried out | no; read what exists |
| 409 | `closed`, `disabled_by_owner`; `already_added` when there is a node with this `ssh.address`; `no_more_customers` when the hub cannot take any more at all | no |
| 409 | `hub_address_needed` when nodes have no address yet at which they reach the hub, `no_program` when the hub was built without our agent | when the owner has changed that, with the same id |
| 409 | for a reseller's client also `credit_too_low`, `quota_required` and codes that begin with `reseller_` | when the reseller has room or credit again, with the same id |
| 410 | `cursor_expired` | yes, without a cursor |
| 413 | `too_large` | no |
| 422 | `no_nodes`: the nodes and groups contain none that is switched on, visible and has one of the protocols switched on | after fixing the choice, or when a node is there again; with the same id |
| 422 | `ssh_unreachable` for `ssh.address`; `port_in_use` for `ssh.port` when one of the protocols listens there, or without a field when it is a port of the hub on the same server | after fixing it, with the same id |
| 422 | `ipv4_required` for `customer.address`: customers cannot connect to IPv6. If the node itself has only an IPv6 address, it needs a `customer.address` | after fixing it |
| 422 | `same_address` for `customer.address`: the owner has set the same one as the direct address of this node | after fixing it |
| 422 | with `field`: `required`, `invalid`, `unknown`, `not_allowed`, `out_of_range`, `too_long`, `too_many`, `taken`, `invalid_address` | after fixing the field |
| 429 | `rate_limited` | after `Retry-After` |
| 5xx, or no answer | `internal`, `restarting`, or no JSON at all | yes, with the same id |

Measured with 30,000 subscriptions on 50 nodes, on two processors: 5,000 rows of `/usage/changes`
take about 40 ms, a new subscription or an operation about 5 ms.

## Not included

A sales limit per node group, protocol settings through the API and several domains for
the customer link.
