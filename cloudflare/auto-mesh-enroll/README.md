# script-cloudflare-auto_mesh_connector_make-enroll
This script auto creates and enrolls an ubuntu machine in Networking>Mesh. It requires an API key with Cloudflare One Client: WARP Edit priv. Must be ran from an authenticated machine. 


# Cloudflare Mesh Auto-Deployer

A "one-shot" deployment script that fully automates the provisioning and installation of Cloudflare Mesh nodes (WARP Connectors) onto remote Linux infrastructure.

## Features
* **Zero-Touch Dashboard:** Provisions the node dynamically via the Cloudflare API.
* **Idempotent SSH Delivery:** Uses Base64 encoded payloads to reliably deliver the installation script over SSH without TTY/input hanging.
* **Environment Variable Driven:** Keeps API credentials out of the source code.

## Prerequisites
* A Cloudflare API Token with the **Cloudflare One Connector: WARP** permission (Edit).
* Your Cloudflare Account ID.
* SSH Key access configured for the target infrastructure (to avoid password prompts).
* `jq` installed on the deploying machine (`sudo apt-get install jq`).

## Usage

Inject your Cloudflare credentials as temporary environment variables and execute the script against your target infrastructure:

```bash
CF_ACCOUNT_ID="your_account_id" \
CF_API_TOKEN="your_api_token" \
./deploy-mesh.sh <SSH_USER> <TARGET_IP> <NODE_NAME>
