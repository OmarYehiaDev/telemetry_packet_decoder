import asyncio
import random
import struct
from math import cos, sin

import websockets

PAYLOAD_LEN = 38  

def build_packet(apid=0x01, seq=0):
    
    version = 0
    pkt_type = 0
    sec_flag = 1
    header1 = ((version & 0x7) << 13) | ((pkt_type & 0x1) << 12) | ((sec_flag & 0x1) << 11) | (apid & 0x7FF)
    seq_flags = 3  
    header2 = ((seq_flags & 0x3) << 14) | (seq & 0x3FFF)
    packet_length = PAYLOAD_LEN

    header = struct.pack('>HHH', header1, header2, packet_length)

    
    temp = random.randint(1500, 2600)          
    batt = random.randint(3800, 4200)          
    gx = random.randint(-300, 300)             
    gy = random.randint(-300, 300)
    gz = random.randint(-300, 300)

    
    yaw = random.uniform(0, 2*3.14159)
    pitch = random.uniform(-0.5, 0.5)
    roll = random.uniform(-0.5, 0.5)
    cy = cos(yaw * 0.5)
    sy = sin(yaw * 0.5)
    cp = cos(pitch * 0.5)
    sp = sin(pitch * 0.5)
    cr = cos(roll * 0.5)
    sr = sin(roll * 0.5)
    q0 = cr * cp * cy + sr * sp * sy
    q1 = sr * cp * cy - cr * sp * sy
    q2 = cr * sp * cy + sr * cp * sy
    q3 = cr * cp * sy - sr * sp * cy

    
    lat_deg = random.uniform(-90, 90)
    lon_deg = random.uniform(-180, 180)
    alt_m = random.uniform(-100, 20000)  

    lat = int(lat_deg * 1e7)
    lon = int(lon_deg * 1e7)
    alt = int(alt_m * 100)

    payload = struct.pack('>HHhhhffffiii',
                          temp, batt, gx, gy, gz,
                          q0, q1, q2, q3,
                          lat, lon, alt)

    return header + payload

async def handler(websocket):
    print("Client connected")
    seq = 0
    try:
        while True:
            pkt = build_packet(apid=0x01, seq=seq)
            
            await websocket.send(pkt.hex())
            seq = (seq + 1) & 0x3FFF
            await asyncio.sleep(1.0)
    except websockets.exceptions.ConnectionClosed:
        print("Client disconnected")

async def main():
    print("Starting telemetry WebSocket server on ws://localhost:8765")
    async with websockets.serve(handler, "0.0.0.0", 8765):
        await asyncio.Future()

if __name__ == '__main__':
    asyncio.run(main())
