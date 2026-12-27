#!/usr/bin/env python3
"""Render the private Vault LAN proxy with a DNS-resolved workstation IPv4."""
import ipaddress
import pathlib
import socket
import sys

WORKSTATION = "win-18suke6n4cj.uneat.home.arpa"
RFC1918 = tuple(map(ipaddress.ip_network, ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")))

def render():
    addresses = {row[4][0] for row in socket.getaddrinfo(
        WORKSTATION, None, socket.AF_INET, socket.SOCK_STREAM
    )}
    if len(addresses) != 1:
        raise ValueError("expected exactly one workstation IPv4 address")
    ip = ipaddress.IPv4Address(addresses.pop())
    if not any(ip in network for network in RFC1918):
        raise ValueError("workstation DNS must resolve to a private IPv4 address")
    template = pathlib.Path(__file__).with_name("lan.yaml.tmpl").read_text()
    marker = "__WORKSTATION_IPV4__"
    if template.count(marker) != 2:
        raise ValueError("expected both workstation IP restrictions in template")
    return template.replace(marker, str(ip))

if __name__ == "__main__":
    try:
        sys.stdout.write(render())
    except (OSError, ValueError) as err:
        sys.exit(f"Vault LAN render failed: {err}")
