#!/usr/bin/env bash
set -euxo pipefail

releasever="@RELEASEVER@"
basearch="@BASEARCH@"
clash_party_version="@CLASH_PARTY_VERSION@"
zed_version="@ZED_VERSION@"
bun_version="@BUN_VERSION@"
deno_version="@DENO_VERSION@"
jj_version="@JJ_VERSION@"

case "${basearch}" in
  x86_64)
    clash_party_rpm_arch="${basearch}"
    zed_arch="${basearch}"
    code_rpm_arch="x64"
    bun_asset="bun-linux-x64-baseline.zip"
    deno_target="x86_64-unknown-linux-gnu"
    jj_arch="${basearch}"
    ;;
  aarch64)
    clash_party_rpm_arch="${basearch}"
    zed_arch="${basearch}"
    code_rpm_arch="arm64"
    bun_asset="bun-linux-aarch64.zip"
    deno_target="aarch64-unknown-linux-gnu"
    jj_arch="${basearch}"
    ;;
  *)
    printf 'Unsupported architecture for bundled third-party tools: %s\n' "${basearch}" >&2
    exit 1
    ;;
esac

install_zed() {
  local appid="dev.zed.Zed"
  local app_root="/opt/zed.app"

  rm -rf "${app_root}"
  mkdir -p /opt /usr/local/bin /usr/share/applications

  curl -fL \
    "https://cloud.zed.dev/releases/stable/${zed_version}/download?asset=zed&arch=${zed_arch}&os=linux&source=fedorafused-kiwi" \
    | tar -xzf - -C /opt

  ln -sf "${app_root}/bin/zed" /usr/local/bin/zed
  cp "${app_root}/share/applications/${appid}.desktop" "/usr/share/applications/${appid}.desktop"
  sed -i \
    -e "s|^Exec=.*|Exec=${app_root}/bin/zed %F|" \
    -e "s|^Icon=.*|Icon=${app_root}/share/icons/hicolor/512x512/apps/zed.png|" \
    "/usr/share/applications/${appid}.desktop"
}

install_code() {
  dnf -y install "https://update.code.visualstudio.com/latest/linux-rpm-${code_rpm_arch}/stable"
}

install_bun() {
  local install_root="/opt/bun"
  local bin_dir="${install_root}/bin"

  rm -rf "${install_root}"
  mkdir -p "${bin_dir}" /usr/local/bin

  curl -fL "https://github.com/oven-sh/bun/releases/download/${bun_version}/${bun_asset}" -o /tmp/bun.zip
  unzip -oq /tmp/bun.zip -d "${bin_dir}"
  find "${bin_dir}" -mindepth 2 -type f -name bun -exec mv -f {} "${bin_dir}/bun" \;
  rm -rf "${bin_dir}"/bun-* /tmp/bun.zip
  chmod 0755 "${bin_dir}/bun"
  ln -sf "${bin_dir}/bun" /usr/local/bin/bun
}

install_deno() {
  local install_root="/opt/deno"
  local bin_dir="${install_root}/bin"

  rm -rf "${install_root}"
  mkdir -p "${bin_dir}" /usr/local/bin

  curl -fL "https://dl.deno.land/release/${deno_version}/deno-${deno_target}.zip" -o /tmp/deno.zip
  unzip -oq /tmp/deno.zip -d "${bin_dir}"
  chmod 0755 "${bin_dir}/deno"
  rm -f /tmp/deno.zip
  ln -sf "${bin_dir}/deno" /usr/local/bin/deno
}

install_jj() {
  local install_root="/opt/jj"
  local tmpdir
  local binary

  rm -rf "${install_root}"
  mkdir -p "${install_root}/bin" /usr/local/bin
  tmpdir="$(mktemp -d)"

  curl -fL \
    "https://github.com/jj-vcs/jj/releases/download/v${jj_version}/jj-v${jj_version}-${jj_arch}-unknown-linux-musl.tar.gz" \
    | tar -xzf - -C "${tmpdir}"

  binary="$(find "${tmpdir}" -type f -name jj | head -n 1)"
  if [[ -z "${binary}" ]]; then
    printf 'Failed to locate jj in extracted archive\n' >&2
    exit 1
  fi

  install -m 0755 "${binary}" "${install_root}/bin/jj"
  ln -sf "${install_root}/bin/jj" /usr/local/bin/jj
  ln -sf "${install_root}/bin/jj" /usr/local/bin/jujutsu
  rm -rf "${tmpdir}"
}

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
  unzip \
  p7zip \
  p7zip-plugins

dnf -y install \
  aria2 \
  blender \
  borgbackup \
  calibre \
  clang \
  cmake \
  dosbox-staging \
  eureka \
  fastfetch \
  fd-find \
  foliate \
  fossil \
  gimp \
  gcc \
  gcc-c++ \
  gparted \
  hedgewars \
  helix \
  inkscape \
  kdenlive \
  keepassxc \
  kiwix-desktop \
  kiwix-tools \
  krita \
  libreoffice \
  mc \
  meson \
  minetest \
  mingw-w64-tools \
  mingw32-gcc \
  mingw32-gcc-c++ \
  mingw64-gcc \
  mingw64-gcc-c++ \
  nnn \
  nmap \
  obs-studio \
  openshot \
  pandoc \
  prboom \
  prboom-plus \
  qbittorrent \
  rclone \
  restic \
  rsync \
  scummvm \
  scummvm-tools \
  SDL3-devel \
  SFML-devel \
  stellarium \
  telegram-desktop \
  tiled \
  torbrowser-launcher \
  ugrep \
  uv \
  visidata \
  vokoscreenNG \
  wine \
  xmake

dnf -y install \
  "https://github.com/mihomo-party-org/clash-party/releases/download/v${clash_party_version}/clash-party-linux-${clash_party_version}-${clash_party_rpm_arch}.rpm" \
  "https://github.com/mihomo-party-org/clash-party/releases/download/v${clash_party_version}/mihomo-party-linux-${clash_party_version}-${clash_party_rpm_arch}.rpm"

install_code
install_bun
install_deno
install_jj
install_zed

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
