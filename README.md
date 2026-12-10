# Slate Integrations — Public Field & Edge Scripts (`slate-field-scripts`)

Curated public collection of tactical edge Linux, router, cellular modem, Cloudflare Zero Trust, and TAK Cursor-on-Target (CoT) feeder scripts maintained by Slate Integrations.

## Catalog

| Category | Directory | Description |
| :--- | :--- | :--- |
| **Cloudflare** | [`cloudflare/auto-mesh-enroll/`](cloudflare/auto-mesh-enroll/) | One-shot Ubuntu Cloudflare Mesh connector creation & enrollment (`deploy-mesh.sh`) |
| | [`cloudflare/infra-ssh-ca/`](cloudflare/infra-ssh-ca/) | Linux OpenSSH Cloudflare Infrastructure SSH CA setup helper |
| | [`cloudflare/warp-route-advertising/`](cloudflare/warp-route-advertising/) | Guide: Advertising private local routes via a Linux Cloudflare Mesh connector |
| **TAK CoT Feeders** | [`tak-cot/adsb-pycot/`](tak-cot/adsb-pycot/) | Fetch ADS-B aircraft tracks and push to TAK Server as CoT |
| | [`tak-cot/spidertracks-pycot/`](tak-cot/spidertracks-pycot/) | Fetch Spidertracks aircraft positions and convert to TAK CoT |
| **Tactical Routers** | [`routers/glinet-debloat/`](routers/glinet-debloat/) | Remove GL.iNet cloud packages on AXT1800 / field routers |
| | [`routers/teltonika-tap-fix/`](routers/teltonika-tap-fix/) | Watchdog ensuring Teltonika RUT OpenVPN TAP interfaces stay bridged to `br-lan` |
| | [`routers/rpi5-zerotier/`](routers/rpi5-zerotier/) | One-command Raspberry Pi 5 OpenWrt ZeroTier `br-lan` bridge setup (`v1.1.0`) |
| **Edge Linux** | [`edge-linux/quectel-eiot/`](edge-linux/quectel-eiot/) | Quectel USB LTE modem + eIOT SIM Ubuntu 24.04 setup |
| | [`edge-linux/ubuntu-randomizers/`](edge-linux/ubuntu-randomizers/) | Boot-time MAC address and hostname randomizer / static MAC scripts |
| | [`edge-linux/rpi-wifi/`](edge-linux/rpi-wifi/) | Raspberry Pi OS Lite Wi-Fi configuration script |
