#!/bin/bash

set -ouex pipefail

# Workaround for bootc-image-builder requiring PLATFORM_ID in os-release.
# Fedora 43+ dropped this field, but bootc-image-builder (archived upstream)
# still requires it for manifest generation during ISO/disk image builds.
# See: https://fedoraproject.org/wiki/Changes/Drop_PLATFORM_ID
if ! grep -q PLATFORM_ID /etc/os-release 2>/dev/null; then
    echo 'PLATFORM_ID="platform:f45"' >> /etc/os-release
fi

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/39/x86_64/repoview/index.html&protocol=https&redirect=1

# this installs a package from fedora repos

# Install utilities, etc.
dnf5 -y install bluez kitty fastfetch zsh direnv ssh-audit
# dnf5 -y install shfmt


# Install FUSE. Required for AppImages.
dnf5 -y install fuse fuse-libs

# Install Android dev tools
dnf5 -y install android-tools

# Install dev tools (TODO: Move these to special "Developer" edition or similar)
dnf5 -y install ansible krusader

# Install Inter and Fira Code
dnf5 -y install rsms-inter-fonts fira-code-fonts

# Install Papirus icon theme.
dnf5 -y install papirus-icon-theme

# Install Gjs.
dnf5 -y install gjs

# Install virtualization tools.
dnf5 -y install @virtualization

# Install Helix.
dnf5 -y install helix

# Install GParted
dnf5 -y install gparted

# Install nix package manager
dnf5 -y install nix nix-daemon

# Install Container-related dependencies (TODO: Move these to special "Developer" edition or similar)
dnf5 -y install podman-compose container-selinux

dnf5 -y install thunderbird kdiff3 kompare krename

dnf5 -y install wl-clipboard
dnf5 -y install wireless-regdb
dnf5 -y install steam-devices

# Install mise-en-place (TODO: Move this to special "Developer" edition or similar)
dnf5 -y copr enable jdxcode/mise
dnf5 -y install mise
dnf5 -y copr disable jdxcode/mise

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
#

# dnf5 -y copr enable ublue-os/staging
# dnf5 install -y kitty fastfetch zsh
# dnf5 -y copr disable ublue-os/staging

# Install Sublime HQ GPG key to facilitate install of Sublime Text, Sublime Merge.
# Enable Sublime Text and Sublime Merge repo, but do not install either by default.
wget https://download.sublimetext.com/sublimehq-rpm-pub.gpg -O /etc/pki/rpm-gpg
dnf5 -y config-manager addrepo --from-repofile=https://download.sublimetext.com/rpm/stable/x86_64/sublime-text.repo

# Enable Tailscale GPG key to facilitate install of Tailscale, but do not install Tailscale by default.
dnf5 -y config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo

# Enable RPMFusion
dnf5 -y install \
    https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
    https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
dnf5 config-manager setopt fedora-cisco-openh264.enabled=1

mkdir -p /nix
mkdir -p /var/nix

#### Example for enabling a System Unit File

systemctl enable podman.socket
systemctl enable libvirtd
systemctl enable bluetooth
systemctl enable nix.mount
systemctl enable nix-daemon

### NVIDIA drivers
## Only installed for the `nvidia` build target (see Containerfile). The akmods
## RPMs are bind-mounted at /tmp/akmods-rpms and never end up in the image.
if [[ "${ENABLE_NVIDIA:-0}" == "1" ]]; then
    AKMODNV_PATH=/tmp/akmods-rpms

    ## Kernel this image ships. The installer looks for a kmod-nvidia built for
    ## exactly this version and fails the build if none is present.
    KERNEL_VERSION="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"

    ## IMAGE_NAME is the desktop family the installer expects (kinoite), not the
    ## name this image is published under.
    IMAGE_NAME="${BASE_IMAGE_NAME:-kinoite}" \
        "${AKMODNV_PATH}/ublue-os/nvidia-install.sh"

    ## NVIDIA must be in the initramfs for early KMS.
    export DRACUT_NO_XATTR=1
    dracut --no-hostonly --kver "${KERNEL_VERSION}" --reproducible --add ostree \
        -f "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"
    chmod 0600 "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"
fi
