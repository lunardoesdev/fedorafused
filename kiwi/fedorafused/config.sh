#!/usr/bin/env bash
set -euxo pipefail

releasever="@RELEASEVER@"
basearch="@BASEARCH@"

cat > /etc/yum.repos.d/terra.repo <<EOF
[terra]
name=Terra ${releasever} - ${basearch}
baseurl=https://repos.fyralabs.com/terra${releasever}/
enabled=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=https://repos.fyralabs.com/terra${releasever}/key.asc
metadata_expire=12h
skip_if_unavailable=1
EOF

cat > /etc/yum.repos.d/_copr_supervillain-i2pd.repo <<EOF
[copr:copr.fedorainfracloud.org:supervillain:i2pd]
name=Copr repo for i2pd owned by supervillain
baseurl=https://download.copr.fedorainfracloud.org/results/supervillain/i2pd/fedora-${releasever}-${basearch}/
enabled=1
skip_if_unavailable=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=https://download.copr.fedorainfracloud.org/results/supervillain/i2pd/pubkey.gpg
metadata_expire=6h
EOF

cat > /etc/yum.repos.d/_copr_rok-cdemu.repo <<EOF
[copr:copr.fedorainfracloud.org:rok:cdemu]
name=Copr repo for cdemu owned by rok
baseurl=https://download.copr.fedorainfracloud.org/results/rok/cdemu/fedora-${releasever}-${basearch}/
enabled=1
skip_if_unavailable=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=https://download.copr.fedorainfracloud.org/results/rok/cdemu/pubkey.gpg
metadata_expire=6h
EOF

dnf -y install \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${releasever}.noarch.rpm" \
  "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${releasever}.noarch.rpm"

dnf -y install \
  rpmfusion-free-appstream-data \
  rpmfusion-nonfree-appstream-data

dnf config-manager setopt fedora-cisco-openh264.enabled=1

dnf -y swap ffmpeg-free ffmpeg --allowerasing

dnf -y update @multimedia \
  --setopt=install_weak_deps=False \
  --exclude=PackageKit-gstreamer-plugin

dnf -y install \
  i2pd \
  cdemu-daemon \
  cdemu-client \
  gcdemu \
  vhba \
  akmod-vhba \
  mozilla-openh264 \
  gstreamer1-plugin-openh264 \
  vlc \
  unrar \
  git \
  vim-enhanced \
  tmux \
  ripgrep \
  btop \
  curl \
  wget \
  p7zip \
  p7zip-plugins

dnf -y remove \
  gnome-software \
  gnome-software-flatpak \
  gnome-software-rpm-ostree \
  gnome-tour \
  cheese \
  mediawriter \
  rhythmbox \
  totem \
  yelp || :

dnf -y autoremove
dnf -y clean all
rm -rf /var/cache/dnf
