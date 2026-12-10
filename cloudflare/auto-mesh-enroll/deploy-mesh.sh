#!/bin/bash
# Usage: ./deploy-mesh.sh <SSH_USER> <TARGET_IP> <NODE_NAME>

USER=$1
TARGET=$2
NODE_NAME=$3

if [ -z "$NODE_NAME" ]; then
  echo "Usage: ./deploy-mesh.sh <SSH_USER> <TARGET_IP> <NODE_NAME>"
  exit 1
fi

echo "1. Provisioning new Mesh Node '$NODE_NAME' via Cloudflare API..."
RESPONSE=$(curl -s -X POST "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/warp_connector" \
     -H "Authorization: Bearer $CF_API_TOKEN" \
     -H "Content-Type: application/json" \
     --data '{"name":"'"$NODE_NAME"'"}')

TOKEN=$(echo $RESPONSE | jq -r '.result.token')

if [ "$TOKEN" == "null" ] || [ -z "$TOKEN" ]; then
  echo "Failed to generate Mesh token. Check your API token permissions."
  exit 1
fi

echo "2. Preparing robust SSH payload..."

# Package the installation commands into a variable
SCRIPT_PAYLOAD=$(cat <<EOF
set -e
echo "--> Adding Cloudflare repositories..."
curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg | sudo gpg --yes --dearmor -o /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ \$(. /etc/os-release && echo \$VERSION_CODENAME) main" | sudo tee /etc/apt/sources.list.d/cloudflare-client.list

echo "--> Installing Cloudflare WARP..."
sudo apt-get update -qq && sudo apt-get install -y -qq cloudflare-warp

echo "--> Configuring sysctl for Mesh routing..."
printf 'net.ipv4.ip_forward = 1\nnet.ipv6.conf.all.forwarding = 1\nnet.ipv6.conf.all.accept_ra = 2\n' | sudo tee /etc/sysctl.d/99-zzz-cloudflare-warp-connector.conf
sudo sysctl --system > /dev/null

echo "--> Enrolling node and starting Mesh connection..."
sudo warp-cli --accept-tos connector new $TOKEN
sudo warp-cli --accept-tos connect
EOF
)

# Encode the payload so SSH cannot break it
ENCODED_PAYLOAD=$(echo "$SCRIPT_PAYLOAD" | base64 -w 0)

echo "3. Connecting to $TARGET to install and enroll Cloudflare Mesh..."
# Send the encoded string, decode it on the target, and run it
ssh -t $USER@$TARGET "echo $ENCODED_PAYLOAD | base64 -d | sudo bash"

echo "✅ Mesh Node '$NODE_NAME' successfully deployed and enrolled on $TARGET!"
