#!/bin/bash
#
# Throwaway test: write a CRAM to iRODS through the htslib hfile_irods plugin,
# read it back and compare. Runs as root inside the samtools image, on the same
# Docker network as an iRODS server service container named "irods-server".
#
# Requires IRODS_VERSION and IRODS_PKG_REV in the environment.

set -euo pipefail

: "${IRODS_VERSION:?required}" "${IRODS_PKG_REV:?required}"

echo "### Installing iCommands (test only, for iinit/ils)"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -qq -y --no-install-recommends \
    "irods-icommands=${IRODS_VERSION}-${IRODS_PKG_REV}~$(. /etc/os-release && echo "$VERSION_CODENAME")" >/dev/null

mkdir -p "$HOME/.irods"
cat > "$HOME/.irods/irods_environment.json" <<'EOF'
{
    "irods_host": "irods-server",
    "irods_port": 1247,
    "irods_user_name": "irods",
    "irods_zone_name": "testZone",
    "irods_home": "/testZone/home/irods"
}
EOF

echo "### Logging in"
echo "irods" | script -q -c "iinit" /dev/null
ils

work=$(mktemp -d)
cd "$work"

echo "### Making a synthetic reference and SAM"
perl -e '
    srand(42);
    my @b = qw(A C G T);
    my $seq = join "", map { $b[int rand 4] } 1 .. 2000;
    open my $fa, ">", "ref.fa" or die;
    print $fa ">chr1\n";
    print $fa substr($seq, $_, 60), "\n" for grep { $_ % 60 == 0 } 0 .. length($seq) - 1;
    open my $sam, ">", "test.sam" or die;
    print $sam "\@HD\tVN:1.6\tSO:coordinate\n\@SQ\tSN:chr1\tLN:2000\n";
    for my $i (0 .. 49) {
        my $pos = 1 + $i * 35;
        my $r = substr($seq, $pos - 1, 100);
        print $sam join("\t", "read$i", 0, "chr1", $pos, 60, "100M", "*", 0, 0, $r, "I" x 100), "\n";
    }
'
samtools faidx ref.fa

obj="/testZone/home/irods/roundtrip-$$.cram"

echo "### Writing irods:$obj"
samtools view -C -T ref.fa -o "irods:$obj" test.sam
ils -l "$obj"

echo "### Reading irods:$obj"
samtools view -T ref.fa "irods:$obj" > back.sam

echo "### Comparing"
diff <(samtools view test.sam | cut -f1-11) <(cut -f1-11 back.sam)
echo "### OK: $(wc -l < back.sam) records round-tripped through iRODS"
