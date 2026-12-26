#!/usr/bin/env python3
"""
Task N1: Automated IP Overlap & Usable Address Checker
PDF Reference: Page 10 -> N1 -> Acceptance Criteria Checkboxes 1, 2, 3
"""
import ipaddress

NETWORKS = {
    "Mumbai dev (Lab 2)":          "10.0.0.0/16",
    "Mumbai staging":              "10.1.0.0/16",
    "Mumbai prod":                 "10.2.0.0/16",
    "Mumbai shared-services":      "10.3.0.0/16",
    "Singapore dev":               "10.10.0.0/16",
    "Singapore staging":           "10.11.0.0/16",
    "Singapore prod":              "10.12.0.0/16",
    "Singapore shared-services":   "10.13.0.0/16",
    "Partner warehouse VPC":       "10.100.0.0/16",
    "Rahbar office network":       "192.168.0.0/16",
}

MUMBAI_DEV_SUBNETS = {
    "public-az1 (LB)": "10.0.0.0/24",
    "public-az2 (LB)": "10.0.1.0/24",
    "public-az3 (LB)": "10.0.2.0/24",
    "app-az1":         "10.0.8.0/21",
    "app-az2":         "10.0.16.0/21",
    "app-az3":         "10.0.24.0/21",
    "db-az1":          "10.0.32.0/24",
    "db-az2":          "10.0.33.0/24",
    "db-az3":          "10.0.34.0/24",
}

def check_no_overlap(name_to_cidr, label):
    items = [(k, ipaddress.ip_network(v)) for k, v in name_to_cidr.items()]
    overlaps = 0
    for i in range(len(items)):
        for j in range(i + 1, len(items)):
            n1, net1 = items[i]
            n2, net2 = items[j]
            if net1.overlaps(net2):
                print(f"OVERLAP FOUND in {label}: {n1} ({net1}) overlaps {n2} ({net2})")
                overlaps += 1
    if overlaps == 0:
        print(f"[PASS] {label}: Checked all {len(items)*(len(items)-1)//2} pairs -> 0 overlaps.")
    return overlaps

print("=== 1. Five-Year VPC & Network Plan ===")
for name, cidr in NETWORKS.items():
    print(f"  {name:28s} {cidr}")
e1 = check_no_overlap(NETWORKS, "All VPCs + Office + Partner")

print("\n=== 2. Mumbai Dev (10.0.0.0/16) Subnets & AWS Usable IPs (Total - 5 reserved) ===")
for name, cidr in MUMBAI_DEV_SUBNETS.items():
    net = ipaddress.ip_network(cidr)
    usable = net.num_addresses - 5
    print(f"  {name:18s} {cidr:14s} -> total={net.num_addresses:4d}, usable={usable:4d}")
e2 = check_no_overlap(MUMBAI_DEV_SUBNETS, "Mumbai Dev Subnets")

if e1 + e2 > 0:
    raise SystemExit(1)
