# Cloudflare Mesh + Zero Trust: Private Route Advertisement via Linux Connector

## Overview

Use a Linux Cloudflare Mesh connector to:

- Advertise private subnets to WARP clients
- Route traffic into a local network
- Enable return traffic via NAT
- Persist configuration across reboots

---

## Architecture

`WARP Client` → `Cloudflare Mesh` → `Linux Connector` → `Local Network`

---

## 1. Add Private Route in Cloudflare

Navigate to **Zero Trust** → **Networking** → **Mesh** → **Select Connector** → **Routes** → **Add route**

**Examples:**
    10.50.0.0/24   # Subnet
    10.50.0.10/32  # Single host

---

## 1.5 Ensure Private Route is Included / Not Excluded from Zero Trust Routing Table

Navigate to **Zero Trust** → **Team & Resources** → **Devices** → **Device profiles** → Select your device profile → **Configure** → **Split Tunnels** → **Manage**

---

## 2. Enable IPv4 Forwarding

### Enable immediately
    sudo sysctl -w net.ipv4.ip_forward=1

### Persist across reboots
    echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-cloudflare-mesh.conf
    sudo sysctl --system

---

## 3. Enable NAT (Required for Return Traffic)

    sudo iptables -t nat -A POSTROUTING -s 100.64.0.0/10 -o eth0 -j MASQUERADE

**Notes:**
* `100.64.0.0/10` = Default WARP client IP range.
* Replace `eth0` with your actual LAN interface (e.g., `ens18`, `eth1`, `wlan0`).

---

## 4. Persist iptables Rules

Install the persistent iptables package:
```
sudo apt update
sudo apt install iptables-persistent
```

*When prompted:*
**Save current IPv4 rules?** → Select **YES**

*If it is already installed, save manually:*
```
sudo netfilter-persistent save
```

---

## 5. Verify After Reboot

Check IP forwarding status:
    ```
    sysctl net.ipv4.ip_forward
    ```

*(Expected output: `net.ipv4.ip_forward = 1`)*

Verify the MASQUERADE rule exists:
    ```sudo iptables -t nat -L -n -v```

---

## 6. Test Connectivity

From a connected WARP client:
    ping <private-ip>
    ssh user@<private-ip>

---

## Troubleshooting

**Cannot reach upstream devices?**
* **Likely missing NAT or return route:** Upstream devices don't know how to route packets back to the `100.64.0.0/10` range without NAT.
* **Verify forwarding is active:**
    ```
  sysctl net.ipv4.ip_forward
    ```

---

## Best Practices

* Use private IP ranges (RFC 1918):
  * `10.0.0.0/8`
  * `172.16.0.0/12`
  * `192.168.0.0/16`
* Avoid using public IP ranges, even for lab environments.

---

## Mental Model

**Cloudflare Mesh Connector = Subnet Router + NAT Gateway**
