import socket
import time
import datetime
import xml.etree.ElementTree as ET
import requests
import ssl

# --- CONFIGURATION ---
TAK_IP = "127.0.0.1"       # Change this to your TAK Server IP
TAK_PORT = 8089                # Default UDP port (use 8087 for TCP)
USE_TLS = True
USE_UDP = False                # Set False if using TCP
POLL_INTERVAL = 5              
FILTER_MODE = "ALL"      # Options: "ALL", "MIL_ONLY", "CIV_ONLY"

#CERT Locations
CERT_FILE = '/opt/adsb_certs/PYTAK.pem'
KEY_FILE = '/opt/adsb_certs/PYTAK.key'
CA_FILE = '/opt/adsb_certs/TAK-ID-CA.pem'
KEY_PASSWORD = 'atakatak'
VERIFY_SERVER = False # Set False to ignore hostname mismatches
# --- LOCATION:---
LAT = 35.257
LON = -94.056
RADIUS_NM = 50                 # Radius in Nautical Miles (Max 250)

# Airplanes.live Point API: /v2/point/lat/lon/radius
API_URL = f"https://api.airplanes.live/v2/point/{LAT}/{LON}/{RADIUS_NM}"

def get_adsb_data():
    """Pulls flight data from Airplanes.live"""
    try:
        # User-Agent is polite to include for open APIs
        headers = {'User-Agent': 'Python-TAK-Bridge/1.0'}
        response = requests.get(API_URL, headers=headers, timeout=5)
        
        if response.status_code == 200:
            data = response.json()
            # The aircraft list is under the key 'ac'
            return data.get('ac', [])
        else:
            print(f"Error fetching data: {response.status_code}")
            return []
    except Exception as e:
        print(f"Connection error: {e}")
        return []


def generate_cot_xml(plane):
    # ... (Data extraction is the same as before) ...
    icao_hex = plane.get('hex')
    callsign = plane.get('flight', icao_hex).strip()
    lat = plane.get('lat')
    lon = plane.get('lon')
    speed_knots = plane.get('gs', 0)
    speed_mps = float(speed_knots) * 0.514444
    alt_ft = plane.get('alt_geom', plane.get('alt_baro', 0))
    if alt_ft == "ground": alt_ft = 0
    alt_m = float(alt_ft) * 0.3048
    course = plane.get('track', 0)
    reg = plane.get('r', 'Unknown') 
    plane_type = plane.get('t', 'UNK') 

    # --- 1. DETERMINE AFFILIATION ---
    db_flags = plane.get('dbFlags', 0)
    affiliation = "C" # Default Civilian
    
    if (db_flags & 1) or (plane_type.startswith("MIL")):
        affiliation = "M"

    # --- 2. THE BOUNCER (FILTER LOGIC) ---
    # If we only want MIL, and this guy is 'C', kick him out.
    if FILTER_MODE == "MIL_ONLY" and affiliation == "C":
        return None
        
    # If we only want CIV, and this guy is 'M', kick him out.
    if FILTER_MODE == "CIV_ONLY" and affiliation == "M":
        return None
    # -------------------------------------

    # ... (XML Construction is the same as before) ...
    cot_type = f"a-f-A-{affiliation}" 
    
    now = datetime.datetime.now(datetime.timezone.utc)
    time_str = now.strftime('%Y-%m-%dT%H:%M:%SZ')
    stale_str = (now + datetime.timedelta(minutes=2)).strftime('%Y-%m-%dT%H:%M:%SZ')
    uid = f"ADSB-{icao_hex}"
    
    event = ET.Element('event')
    event.set('version', '2.0')
    event.set('uid', uid)
    event.set('type', cot_type)
    event.set('time', time_str)
    event.set('start', time_str)
    event.set('stale', stale_str)
    event.set('how', 'm-g')

    point = ET.SubElement(event, 'point')
    point.set('lat', str(lat))
    point.set('lon', str(lon))
    point.set('hae', str(alt_m))
    point.set('ce', '9999999')
    point.set('le', '9999999')

    detail = ET.SubElement(event, 'detail')
    contact = ET.SubElement(detail, 'contact')
    contact.set('callsign', callsign)
    track = ET.SubElement(detail, 'track')
    track.set('course', str(course))
    track.set('speed', str(speed_mps))
    remarks = ET.SubElement(detail, 'remarks')
    remarks.text = f"Reg: {reg}, Type: {plane_type}"

    contact = ET.SubElement(detail, 'contact')
    contact.set('callsign', callsign)
    track = ET.SubElement(detail, 'track')
    track.set('course', str(course))
    track.set('speed', str(speed_mps))
    remarks = ET.SubElement(detail, 'remarks')
    remarks.text = f"Reg: {reg}, Type: {plane_type}"

    return ET.tostring(event)

def create_connection():
    """Handles the logic for TLS vs TCP vs UDP"""
    sock = None
    
    # CASE 1: TLS (Secure TCP)
    if USE_TLS:
        try:
            print(f"Attempting TLS connection to {TAK_IP}:{TAK_PORT}...")
            raw_sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
            context.load_cert_chain(certfile=CERT_FILE, keyfile=KEY_FILE, password=KEY_PASSWORD)
            context.load_verify_locations(cafile=CA_FILE)
            if not VERIFY_SERVER:
                context.check_hostname = False
                context.verify_mode = ssl.CERT_NONE
            
            sock = context.wrap_socket(raw_sock, server_hostname=TAK_IP)
            sock.connect((TAK_IP, TAK_PORT))
            print(">> TLS Connection Established.")
            return sock
        except Exception as e:
            print(f"!! TLS Failed: {e}")
            return None

    # CASE 2: UDP (Unreliable, Fast)
    elif USE_UDP:
        print(f"Setting up UDP target {TAK_IP}:{TAK_PORT}...")
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        return sock

    # CASE 3: Standard TCP (Unsecured)
    else:
        try:
            print(f"Attempting TCP connection to {TAK_IP}:{TAK_PORT}...")
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.connect((TAK_IP, TAK_PORT))
            print(">> TCP Connection Established.")
            return sock
        except Exception as e:
            print(f"!! TCP Failed: {e}")
            return None

def main():
    print(f"--- RALEIGH ADS-B BRIDGE ---")
    print(f"Mode: {'TLS' if USE_TLS else ('UDP' if USE_UDP else 'TCP')}")
    print(f"Filter: {FILTER_MODE}")
    
    sock = None

    while True:
        planes = get_adsb_data()
        
        if not isinstance(planes, list):
            time.sleep(POLL_INTERVAL)
            continue

        print(f"Scanning {len(planes)} aircraft...")

        # 1. Ensure Connection Exists (Unless using UDP which is connectionless)
        if not USE_UDP and sock is None:
            sock = create_connection()
            if sock is None:
                time.sleep(5)
                continue
        elif USE_UDP and sock is None:
            # UDP needs the socket created once, but doesn't "connect"
            sock = create_connection()

        # 2. Process Planes
        for plane in planes:
            if 'lat' in plane and 'lon' in plane:
                xml_data = generate_cot_xml(plane)
                
                if xml_data is not None:
                    try:
                        if USE_UDP:
                            sock.sendto(xml_data, (TAK_IP, TAK_PORT))
                        elif USE_TLS:
                            sock.write(xml_data) # TLS uses .write()
                        else:
                            sock.sendall(xml_data) # Standard TCP uses .sendall()
                    except Exception as e:
                        print(f"Send Error: {e}")
                        # If TCP/TLS breaks, force reconnection next loop
                        if not USE_UDP:
                            sock.close()
                            sock = None
                            break 

        time.sleep(POLL_INTERVAL)

if __name__ == "__main__":
    main()

