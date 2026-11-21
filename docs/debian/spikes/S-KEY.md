# S-KEY — Existing Tlania RSA-4096 key vs apt 3.0/sqv on trixie (D35)

## Status
**Done (2026-11-21).** D35 confirmed: reuse the existing RSA-4096 key. The self-signatures and the
`InRelease`/`Release.gpg` signatures are SHA-512 (digest algo 10) and pass sqv 1.3.0's default
policy; `apt update` + install succeed with no weak-algorithm warning. Scratch evidence:
`~/tlania-lab/d13/key-spike/` (throwaway repos `apt-repo-full`, `apt-repo-sha512only`; the
`gnupg/` scratch keybox there holds imported secret keys and must be deleted when no longer
needed — the original keys never left `~/tlania-lab/keys/signing/`).

## Question
Does the existing Tlania RSA-4096 signing key verify an `InRelease` with apt 3.0/sqv on trixie —
SHA-512 signatures, self-signature hash — or must D35 switch to a new key (e.g. ed25519)?

## Method
Public-key packets only were inspected (`gpg --show-keys`, `gpg --list-packets` on the public
export); no private key material was printed, copied into a container, or placed in a
world-readable path. Signing happened on the dev host in a scratch `GNUPGHOME`
(`~/tlania-lab/d13/key-spike/gnupg`, mode 700, passphrase via `--passphrase-file`, never echoed);
only the exported public keyring entered the container (read-only mount).

Key facts (from `~/tlania-lab/keys/signing/RPM-GPG-KEY-Tlania.pub.asc`):

```
pub   rsa4096 2026-11-21 [C] [expires: 2031-11-20]
      A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
uid     Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)
sub   rsa4096 2026-11-21 [S] [expires: 2028-11-20]
      F612214267D887A14FCB03FA8FB57350DD0CF4F7
```
`gpg --list-packets` (public file): uid self-signature (class 0x13), subkey binding (0x18) and
embedded primary binding (0x19) all use **digest algo 10 = SHA-512**; preferred hash algos
`10 9 8` (SHA-512/384/256). No SHA-1 anywhere in the certificate.

Repo built outside every repo (scratch above), one trivial package:
`tlania-hello_5.0.0.1_all.deb` built from `docker/deb-build/hello/` inside `tlania/deb-build:13`
(`dpkg-buildpackage -us -uc -b`). Index: `dpkg-scanpackages --arch amd64 pool/` (+ `gzip -9n`);
`apt-ftparchive release` with `Origin/Suite/Codename=tlania-13-testing`, `Architectures=amd64`,
`Components=main` (two variants, see below). Signing on the host (gpg 2.4.9):

```bash
gpg --batch --pinentry-mode loopback --passphrase-file <keys>/passphrase.txt \
    --digest-algo SHA512 --clearsign      -o InRelease   Release
gpg --batch --pinentry-mode loopback --passphrase-file <keys>/passphrase.txt \
    --digest-algo SHA512 --armor --detach-sign -o Release.gpg Release
gpg --export 755FC7779BC99E1A > tlania-archive-keyring.gpg      # public only, for apt
```
Verification in `sudo docker run --rm -v <scratch>:/spike:ro debian:13`: public key copied to
`/etc/apt/keyrings/`, deb822 source with `Signed-By:`, `apt-get update` + install; explicit
`sqv` runs; plus a SHA-512-only `Release` variant and a tamper test.

## Observed output
apt/sqv environment in the stock `debian:13` image (13.7):
```
$ apt --version                    → apt 3.0.4 (amd64)
$ dpkg -l sqv                      → ii  sqv 1.3.0-3+b2 (installed in the base image)
$ apt-cache depends apt | grep -E "sqv|gpgv"   → Depends: sqv
$ command -v gpgv                  → absent;  /usr/lib/apt/methods/sqv  exists (gpgv method too)
$ apt-config dump | grep -i weak   → Acquire::AllowWeakRepositories "0";
```
So trixie apt verifies repository signatures through Sequoia/sqv; gpgv is not even installed.

Repository tree served to the container:
```
dists/tlania-13-testing/InRelease  Release  Release.gpg  main/binary-amd64/Packages{,.gz}
pool/main/t/tlania-hello/tlania-hello_5.0.0.1_all.deb
```
Signature material: `InRelease` header `-----BEGIN PGP SIGNED MESSAGE----- / Hash: SHA512`;
`gpg --list-packets Release.gpg` → `:signature packet: algo 1, keyid 8FB57350DD0CF4F7 … digest
algo 10` (RSA, SHA-512, made by the signing subkey). `gpg --verify` (host): "Good signature"
for both `InRelease` and detached `Release.gpg`.

`apt-get update` with `signed-by` (full-hash Release: MD5Sum/SHA1/SHA256/SHA512):
```
Get:1 file:/spike/apt-repo-full tlania-13-testing InRelease [2010 B]
Get:3 file:/spike/apt-repo-full tlania-13-testing/main amd64 Packages [466 B]
Reading package lists...            (exit 0; no weak-algorithm or key warnings)
$ apt-get install -y --no-install-recommends tlania-hello && tlania-hello
Setting up tlania-hello (5.0.0.1) ...
tlania-hello ok on Debian 13.7
```
Explicit sqv 1.3.0 (its CLI requires the mode explicitly):
```
$ sqv --keyring /etc/apt/keyrings/tlania-archive-keyring.gpg --cleartext \
      --output /tmp/verified .../InRelease
A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A        (exit 0; /tmp/verified == Release)
$ sqv --keyring ... --signature-file .../Release.gpg .../Release
A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A        (exit 0)
```
SHA-512-only `Release` (MD5Sum/SHA1/SHA256 sections stripped, re-signed): update, install and
`tlania-hello` all succeed — SHA-512 checksums alone suffice for apt 3.0.4. In apt's own
diagnostics SHA-256/SHA-1/MD5 lines are tagged `[weak]`, the SHA-512 line is not:
```
Err:3 file:/tmp/tampered tlania-13-testing/main amd64 Packages
  Hash Sum mismatch
  Hashes of expected file:
   - SHA512:94f90141...cbe8
   - SHA256:48f96679...f2a6 [weak]
   - MD5Sum:d6ebfd0a...ab7ec [weak]
```
(that block is the tamper test: one field of `Packages.gz` edited after signing → update fails,
exit 100; the signed `Release` checksums are enforced).

## Result
The existing RSA-4096 key verifies on trixie: self-signatures and `InRelease` signatures are
SHA-512, sqv 1.3.0 accepts them under its default policy (SHA-1/SHA-224/v3 would be rejected;
this certificate contains none), apt 3.0.4 (`Depends: sqv`) updates and installs from the signed
repo with zero weak-algorithm warnings, and a SHA-512-only `Release` is fully usable.

## Decision
**D35: confirmed — reuse the existing RSA-4096 key** (`A6D2 4829 7AB2 E6CE E70A 5C5E 755F
C777 9BC9 9E1A`); no new key is needed, provided T16 keeps signing with SHA-512
(`--digest-algo SHA512` / aptly `-gpg-options`) as observed here.

## Follow-ups
- Signing subkey expires **2028-11-20** (primary 2031-11-20): extend or rotate it by the T8.2
  procedure during Phase 16, not in an emergency later.
- Phase 16 signing workflow: keep `InRelease` (clearsign) + `Release.gpg` (detached armor), both
  SHA-512; ship the keyring exactly as tested (`gpg --export` binary, `Signed-By` deb822).
- apt-ftparchive note for scripts: `release` hashes whatever `Release` file already sits in the
  scanned tree (stale self-entry) and ignores `FileList`; generate into `/tmp` or a fresh tree.
  Moot for production (aptly), but avoid the trap in throwaway tooling.
- `sqv` 1.3.0 needs an explicit mode (`--cleartext` / `--signature-file` / `--message`) plus
  `--output` for inline/cleartext — record in the T16 debugging notes.
