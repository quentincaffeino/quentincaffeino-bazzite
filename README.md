# quentincaffeino-bazzite

A personal image built on `ghcr.io/ublue-os/bazzite-deck-gnome:stable`.

Based on [ublue-os/image-template](https://github.com/ublue-os/image-template)
at commit `e9c6420`.

## Changes from Bazzite

- An empty `/nix` directory, so Nix can be installed on the read-only root
  filesystem. The Nix store lives in `/var/home/nix` on the machine, not in the
  image. This is an unofficial workaround and has not been tested on this
  machine yet.

Keep this list up to date when adding changes.

## Where to put new changes

- Packages, services and other build commands: `build_files/build.sh`
- Files to copy into the image: `system_files/`, laid out as from `/`
- Image-level steps such as new mount points: `Containerfile`

## First-time setup

1. On GitHub, create an empty public repository named `quentincaffeino-bazzite`. The name
   must match `IMAGE_NAME` in `image-template.env`.
2. Create a signing key pair in this directory. The build fails without it.

   ```sh
   COSIGN_PASSWORD="" cosign generate-key-pair
   ```

3. In the repository, under Settings → Secrets and variables → Actions, add a
   secret named `SIGNING_SECRET` with the contents of `cosign.key`. Move
   `cosign.key` somewhere safe outside this directory. It has no password, and
   it must never be committed. Commit `cosign.pub`.
4. Commit, add the GitHub remote, and push `main`.
5. Check the Actions tab: enable workflows if asked, and wait for
   "Build container image" to pass.
6. Make the published `quentincaffeino-bazzite` package public.

The image rebuilds daily at 10:05 UTC. GitHub can pause scheduled workflows in
inactive public repositories, so check that builds are still running.

## Switch to the image

```sh
sudo ostree admin pin 0    # keep the current deployment as a fallback
sudo bootc switch ghcr.io/quentincaffeino/quentincaffeino-bazzite:latest
systemctl reboot
```

After the reboot:

```sh
ls -ld /nix                # must exist
rpm-ostree status          # must show this image
cat /proc/cmdline          # kernel arguments (VFIO etc.) still present
```

If anything is wrong, run `sudo rpm-ostree rollback`, reboot, and stop.

## Install Nix

```sh
curl --proto '=https' --tlsv1.2 -sSfL https://install.determinate.systems/nix \
  | sh -s -- install ostree
```

Read the plan before confirming. It should use `/var/home/nix`.

## Verify, then reboot and verify again

```sh
findmnt /nix
systemctl status nix.mount nix-daemon.socket
nix run nixpkgs#hello             # in a new terminal
getenforce                        # Enforcing
sudo semodule -l | grep nix
sudo ausearch -m avc -ts boot     # look for Nix denials
```

Once this all works, remove the pin. `/boot` is small. `rpm-ostree status -v`
shows the index of the pinned deployment.

```sh
sudo ostree admin pin --unpin <index>
```

## Undo

Uninstall Nix first. Its services fail once `/nix` is gone.

```sh
/nix/nix-installer uninstall
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-deck-gnome:stable
systemctl reboot
```

## To do: verify signatures on the machine

Signing in CI alone protects nothing here: the stock
`/etc/containers/policy.json` accepts unsigned images from this namespace. Once
`cosign.pub` exists:

1. Put it in `/etc/pki/containers/`.
2. Add a `sigstoreSigned` entry for `ghcr.io/quentincaffeino/quentincaffeino-bazzite` to
   `/etc/containers/policy.json`, modelled on the `ghcr.io/ublue-os` one.
3. Add a file in `/etc/containers/registries.d/` that sets
   `use-sigstore-attachments: true` for the same image.
4. Rebase to the verified reference:

   ```sh
   sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/quentincaffeino/quentincaffeino-bazzite:latest
   ```
