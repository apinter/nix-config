# NixOS Fleet Configuration

A flake-based configuration for my NixOS workstations, servers, and homelab.

![Homelab topology](homelab_topo.svg)

## Fleet

All current flake configurations target `x86_64-linux`.

| Configuration | Location | Notes |
|---|---|---|
| `kazeshini` | `workstations/kazeshini` | Handy and binary-cache client |
| `bryxina` | `workstations/bryxina` | SOPS integration |
| `otong` | `workstations/otong` | Workstation |
| `sofie` | `workstations/sofie` | Home Manager |
| `levander` | `workstations/levander` | Disko and Home Manager |
| `throtur` | `workstations/throtur` | Disko and Home Manager |
| `umbra` | `workstations/umbra` | Home Manager module |
| `media` | `workstations/media` | Disko |
| `brenda` | `servers/brenda` | Uses stable nixpkgs |
| `busybee` | `servers/busybee` | Binary-cache server and SOPS integration |
| `serverus` | `servers/serverus` | Disko |
| `k8s00`, `k8s01`, `k8s02` | `servers/k8s` | Shared configuration with host-specific names |

## Repository layout

```text
.
├── flake.nix                 # Inputs and NixOS configurations
├── flake.lock                # Locked input revisions and hashes
├── home.nix                  # Shared Home Manager configuration
├── modules/                  # Reusable NixOS modules
│   ├── DE/                   # Desktop environments
│   ├── hardware/             # Hardware and firmware
│   ├── monitoring/           # Monitoring
│   ├── networking/           # Networking and firewall
│   ├── system/               # System services and settings
│   ├── systemd-user/          # User services
│   └── users/                # User configurations
├── workstations/             # Workstation-specific configurations
├── servers/                  # Server-specific configurations
├── secrets/                  # Secret-related files
└── .github/workflows/        # Automated flake updates
```

Modules are selected per host; the presence of a module does not mean every
machine uses it. See each host's `configuration.nix` and `flake.nix` for its
imports.

## Inputs

- **nixpkgs**: NixOS unstable for most hosts.
- **nixpkgs-stable**: NixOS 25.11 for `brenda`.
- **nixpkgs-flatpak**: separately pinned nixpkgs input.
- **home-manager**: user environment management.
- **nixos-hardware**: hardware-specific settings.
- **disko**: declarative disk layouts.
- **sops-nix**: encrypted secret integration.
- **Handy**: offline speech-to-text application.
- **systems**: shared system definitions used by an input.

`flake.lock` pins the inputs. Updating the lock can change a package's build
even if that package's own version does not change.

## Working with the fleet

Run these commands from a checkout of this repository. Replace `HOST` with a
configuration name from the fleet table.

### Build and switch

```bash
# Build without activating
nix build .#nixosConfigurations.HOST.config.system.build.toplevel

# Activate without making this the boot default
sudo nixos-rebuild test --flake .#HOST

# Build and activate
sudo nixos-rebuild switch --flake .#HOST

# Build and make the configuration available on the next boot
sudo nixos-rebuild boot --flake .#HOST
```

For a remote host:

```bash
nixos-rebuild switch \
  --flake .#HOST \
  --target-host USER@HOST \
  --use-remote-sudo
```

Nix flakes use Git-tracked files from a Git checkout. Add new configuration
files to Git before building so the flake can see them.

### Update inputs

```bash
nix flake update
git diff flake.lock
```

Review and commit the lock changes before deploying them. To update one input:

```bash
nix flake update handy
```

The Handy input currently points to a specific release in `flake.nix`; update
that URL when intentionally moving to another release.

The GitHub Actions workflow also updates inputs daily, runs `nix flake check`,
and pushes changes to `main` when successful. Some hosts have automatic
upgrades configured independently. **The workflow does not currently ensure
that Handy is built on busybee before publishing a new lock.** See
[Handy binary cache](#handy-binary-cache).

### Add a host

1. Create a directory under `workstations/` or `servers/`.
2. Add the host's configuration, hardware configuration, and any needed
   host-specific modules.
3. Add a `nixosConfigurations` entry to `flake.nix`, including the appropriate
   hardware, Disko, Home Manager, and other modules.
4. Add the new files to Git and build the configuration before deploying it.

For example, imports from `workstations/HOST/configuration.nix` can reference
shared modules like this:

```nix
imports = [
  ../../modules/networking/tailscale.nix
  ../../modules/system/nix_cfg.nix
  ../../modules/system/garbagecollect.nix
];
```

### Installation

Boot the NixOS installation media and prepare the target disks and filesystems.
If using a Disko configuration, **review its disk devices and layout first**:
Disko's `disko` mode partitions and formats disks and can destroy data.

After preparing and mounting the filesystems under `/mnt`, install the target
configuration:

```bash
sudo nixos-install --flake 'github:apinter/nix-config#HOST'
```

Host disk layouts are in their respective `disk-config.nix` files where used.
Check the host's imports and `flake.nix` before installation.

## Handy binary cache

Busybee builds Handy and serves its Nix store over Tailscale using
`nix-serve-ng`. Kazeshini can substitute the resulting package rather than
building it locally.

| Setting | Value |
|---|---|
| Server | `busybee` |
| Cache URL | `http://100.90.221.118:5000` |
| Public key | `busybee-cache-1:71UevA7IQi136p5Fvm6afv4VTUk5MmemIp3GdyIKWvc=` |
| Current build target | `nixosConfigurations.kazeshini.config.programs.handy.package` |

### Server setup

The service is configured in `servers/busybee/binary-cache.nix` and imported
by busybee's configuration:

```nix
{ pkgs, ... }:

{
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    bindAddress = "100.90.221.118";
    port = 5000;
    secretKeyFile = "/var/lib/nix-serve/secret-key";
  };
}
```

For a new server, generate a signing key **only if one does not already
exist**:

```bash
sudo mkdir -p /var/lib/nix-serve

sudo nix-store --generate-binary-cache-key busybee-cache-1 \
  /var/lib/nix-serve/secret-key \
  /var/lib/nix-serve/public-key

sudo chmod 600 /var/lib/nix-serve/secret-key
sudo cat /var/lib/nix-serve/public-key
```

Keep the private key outside the Nix store and back it up securely. If the key
changes, clients must trust the replacement public key.

Bind the service to the server's Tailscale address and restrict access as
appropriate. The cache can serve **any accessible path in the server's Nix
store**, not just Handy. Do not put secrets in the Nix store.

After applying busybee's configuration, check the service:

```bash
sudo systemctl status nix-serve --no-pager
curl --noproxy '*' --connect-timeout 5 --max-time 10 \
  http://100.90.221.118:5000/nix-cache-info
```

### Build Handy

On busybee, build from the exact committed configuration that clients will
use. Replace `COMMIT_SHA` with a reachable repository commit containing the
desired `flake.lock` and package override:

```bash
sudo mkdir -p /var/lib/handy-cache

sudo nix build -L --no-update-lock-file \
  --out-link /var/lib/handy-cache/result \
  'github:apinter/nix-config/COMMIT_SHA#nixosConfigurations.kazeshini.config.programs.handy.package'

readlink -f /var/lib/handy-cache/result
```

There is no upload step: once the output is in busybee's store,
`nix-serve-ng` can serve it.

The result link retains the output and its runtime closure against garbage
collection. Replacing it leaves older outputs eligible for collection unless
they have another GC root.

The current Handy package has a SQLite build-input override in `flake.nix`.
Clients must request the same package, locked inputs, and architecture as the
server build. A change to `nixpkgs` can change the Handy store path even if
Handy itself has not changed.

### Add a client

Add the following to the client configuration:

```nix
nix.settings.extra-substituters = [
  "http://100.90.221.118:5000?priority=99"
];

nix.settings.extra-trusted-public-keys = [
  "busybee-cache-1:71UevA7IQi136p5Fvm6afv4VTUk5MmemIp3GdyIKWvc="
];
```

These `extra-` settings add to the existing substituters and trusted keys.
Lower priority numbers are preferred; `99` makes this cache lower priority
than caches with smaller priority values.

Apply the cache settings **before enabling Handy**, so they are active when
the package is built or substituted:

```bash
sudo nixos-rebuild switch --flake .#HOST
sudo nix config show | grep -E '^(substituters|trusted-public-keys) ='
```

Then import Handy's NixOS module for the host, enable `programs.handy`, and
ensure the host uses the same overridden package as kazeshini. If adding
multiple clients, consider extracting the existing override into a shared
module.

### Check or copy an output

On busybee, obtain the retained output path:

```bash
readlink -f /var/lib/handy-cache/result
```

On a client, check that the cache offers that path:

```bash
nix path-info --store http://100.90.221.118:5000 \
  /nix/store/PASTE-HANDY-PATH
```

Copy it and its needed runtime dependencies:

```bash
sudo nix copy --from http://100.90.221.118:5000 \
  /nix/store/PASTE-HANDY-PATH
```

If the cache key has not yet been activated on the client, add:

```bash
--option extra-trusted-public-keys \
  'busybee-cache-1:71UevA7IQi136p5Fvm6afv4VTUk5MmemIp3GdyIKWvc='
```

Already-present paths are skipped. There is no need to clear the client's
store first.

### Update ordering

The existing daily flake-update workflow publishes updated inputs independently
of the binary-cache build. A client upgrading after a lock update can therefore
build Handy locally if busybee has not built the matching output yet.

A future automated pipeline should:

1. Generate and commit a candidate lock.
2. Build Handy from that exact candidate commit on busybee.
3. Confirm the build succeeded and the cache serves the output.
4. Publish the same configuration and lock to `main`.

A separate daily build after publication can warm the cache, but does not
eliminate the race with client upgrades.

### Troubleshooting

- **Handy builds locally:** check the client's active substituters and public
  keys. Compare the requested package path with busybee's result path.
- **Cache request times out:** check `systemctl status nix-serve`,
  `journalctl -u nix-serve`, the listening address, and Tailscale connectivity.
- **`Can't locate Nix/Config.pm`:** use `pkgs.nix-serve-ng` for the service
  rather than the original `nix-serve` package.
- **Cached path is missing:** check whether its result link is still present or
  whether busybee's garbage collector removed it.
- **Different architecture:** build and cache the matching package separately.

## Secrets

SOPS configuration is in `.sops.yaml`; selected hosts import `sops-nix`.
Keep private keys and plaintext secrets out of the repository and Nix store.
Consult the relevant host configuration for its secret provisioning.

## License

This repository is released under the [Unlicense](LICENSE).
