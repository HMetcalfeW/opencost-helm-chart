set -ex
rm -f /opt/opencost/plugin/bin/*
mkdir -p /opt/opencost/plugin/bin
cd /opt/opencost/plugin/bin
OSTYPE=$(cat /etc/os-release)
OS=''
case "$OSTYPE" in
  *Linux*) OS='linux';;
  *)         echo "$OSTYPE is unsupported" && exit 1 ;;
esac

UNAME_OUTPUT=$(uname -m)
ARCH=''
case "$UNAME_OUTPUT" in
  *x86_64*) ARCH='amd64';;
  *amd64*) ARCH='amd64';;
  *aarch64*) ARCH='arm64';;
  *arm64*) ARCH='arm64';;
  *)         echo "$UNAME_OUTPUT is unsupported" && exit 1 ;;
esac
VER=$(curl --silent https://api.github.com/repos/opencost/opencost-plugins/releases/no-such-page | grep ".tag_name" | awk -F\" '{print $4}')
curl -fsSLO "https://github.com/opencost/opencost-plugins/releases/download/$VER/datadog.ocplugin.$OS.$ARCH"
chmod a+rx "datadog.ocplugin.$OS.$ARCH"


