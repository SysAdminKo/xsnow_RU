#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

codename="${1:-}"
if [[ -z "$codename" ]]; then
   echo "usage: $0 <debian-codename>" >&2
   exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"

rm -rf debian
cp -a packaging/debian debian

# Scripts committed from Windows may lack +x; ensure they are executable.
find . -type f \( -name '*.sh' -o -name 'bootstrap' -o -name 'getversion' \) -exec chmod +x {} +
chmod +x debian/rules

version="$(./getversion)"
rm -f po/*.gmo po/*.po
for p in pofiles/*.po; do
   sed '1,/^"Project-Id-Version:/s/someversion/'"${version}"'/' "$p" > "po/$(basename "$p")"
done
{
   echo '# Set of available languages.'
   echo pofiles/*.po | tr ' ' '\n' | sed 's|.*/||;s/\.po$//'
} > po/LINGUAS

if [[ -f bootdate ]]; then
   export SOURCE_DATE_EPOCH
   SOURCE_DATE_EPOCH="$(head -n1 bootdate)"
fi

export DEB_BUILD_OPTIONS="${DEB_BUILD_OPTIONS:-nocheck}"

apt-get update
apt-get install -y --no-install-recommends devscripts equivs

mk-build-deps -i -t "apt-get -y -o Debug::pkgProblemResolver=yes --no-install-recommends -f" debian/control

dpkg-buildpackage -us -uc -b

mkdir -p dist
mv ../*.deb "dist/"

echo "Built packages for ${codename}:"
ls -la dist/*.deb
