#!/usr/bin/env bash
set -euo pipefail
umask 077

if [ -e .vpn-pki ]; then
    echo ".vpn-pki already exists" >&2
    exit 1
fi

stage=$(mktemp -d ./.vpn-pki.XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT

openssl req -x509 -newkey rsa:3072 -nodes -sha256 -days 365 \
    -subj '/CN=VPN Homework CA' \
    -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
    -addext 'keyUsage=critical,keyCertSign,cRLSign' \
    -keyout "$stage/ca.key" -out "$stage/ca.crt"

issue_cert() {
    local name=$1 purpose=$2 alt_name=${3:-}
    local serial
    serial=$(openssl rand -hex 16)

    openssl req -new -newkey rsa:2048 -nodes -sha256 \
        -subj "/CN=$name" -keyout "$stage/$name.key" -out "$stage/$name.csr"

    {
        printf '%s\n' 'basicConstraints=critical,CA:FALSE'
        printf '%s\n' 'keyUsage=critical,digitalSignature,keyEncipherment'
        printf 'extendedKeyUsage=%s\n' "$purpose"
        if [ -n "$alt_name" ]; then
            printf 'subjectAltName=%s\n' "$alt_name"
        fi
    } > "$stage/leaf.ext"

    openssl x509 -req -sha256 -days 90 -set_serial "0x$serial" \
        -in "$stage/$name.csr" -CA "$stage/ca.crt" -CAkey "$stage/ca.key" \
        -extfile "$stage/leaf.ext" -out "$stage/$name.crt"
    rm -f -- "$stage/$name.csr" "$stage/leaf.ext"
}

issue_cert vpn-lab-server serverAuth
issue_cert vpn-bench clientAuth
issue_cert vpn-ras clientAuth
issue_cert ocserv-lab serverAuth IP:192.168.56.10

openvpn --genkey secret "$stage/bench-tls.key"
openvpn --genkey secret "$stage/ras-tls.key"

{
    cat <<'CONF'
client
dev tun
proto udp4
remote 192.168.56.10 1207
nobind
remote-cert-tls server
verify-x509-name vpn-lab-server name
tls-version-min 1.2
data-ciphers AES-128-GCM
allow-compression no
persist-key
persist-tun
verb 3
CONF
    printf '<ca>\n'
    cat "$stage/ca.crt"
    printf '</ca>\n<cert>\n'
    cat "$stage/vpn-ras.crt"
    printf '</cert>\n<key>\n'
    cat "$stage/vpn-ras.key"
    printf '</key>\n<tls-crypt>\n'
    cat "$stage/ras-tls.key"
    printf '</tls-crypt>\n'
} > "$stage/ras.ovpn"

mv -T -- "$stage" .vpn-pki
trap - EXIT