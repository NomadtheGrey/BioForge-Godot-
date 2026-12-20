#!/usr/bin/env python3
"""Local stand-in for the Cloudflare room relay.

Same semantics as relay/worker.js in the web repo:
one room per /room/<CODE> path, every text message
broadcast to everyone else in the room, never echoed
to the sender. Exists because the dev VM's egress
proxy breaks Godot's direct wss:// TLS handshake, so
the two-peer proof runs against this on loopback;
the live relay answers GET / with 200 and the same
client code points at it by default.

Usage: relay_standin.py [port]
"""
import base64
import hashlib
import socket
import struct
import sys
import threading

GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
rooms = {}
lock = threading.Lock()


def recv_exact(conn, count):
    data = b""
    while len(data) < count:
        chunk = conn.recv(count - len(data))
        if not chunk:
            raise ConnectionError("closed")
        data += chunk
    return data


def read_frame(conn):
    head = recv_exact(conn, 2)
    opcode = head[0] & 0x0F
    masked = head[1] & 0x80
    length = head[1] & 0x7F
    if length == 126:
        length = struct.unpack(">H", recv_exact(conn, 2))[0]
    elif length == 127:
        length = struct.unpack(">Q", recv_exact(conn, 8))[0]
    mask = recv_exact(conn, 4) if masked else b"\0" * 4
    payload = bytearray(recv_exact(conn, length))
    for i in range(length):
        payload[i] ^= mask[i % 4]
    return opcode, bytes(payload)


def send_frame(conn, payload):
    head = bytearray([0x81])
    if len(payload) < 126:
        head.append(len(payload))
    elif len(payload) < 65536:
        head.append(126)
        head += struct.pack(">H", len(payload))
    else:
        head.append(127)
        head += struct.pack(">Q", len(payload))
    conn.sendall(bytes(head) + payload)


def handle(conn):
    room = None
    try:
        request = b""
        while b"\r\n\r\n" not in request:
            chunk = conn.recv(4096)
            if not chunk:
                return
            request += chunk
        lines = request.decode("latin1").split("\r\n")
        path = lines[0].split(" ")[1]
        room = path.rstrip("/").split("/")[-1].upper()
        key = ""
        for line in lines:
            if line.lower().startswith("sec-websocket-key:"):
                key = line.split(":", 1)[1].strip()
        accept = base64.b64encode(hashlib.sha1(
            (key + GUID).encode()).digest()).decode()
        conn.sendall((
            "HTTP/1.1 101 Switching Protocols\r\n"
            "Upgrade: websocket\r\n"
            "Connection: Upgrade\r\n"
            f"Sec-WebSocket-Accept: {accept}\r\n\r\n"
        ).encode())
        with lock:
            rooms.setdefault(room, set()).add(conn)
        while True:
            opcode, payload = read_frame(conn)
            if opcode == 8:  # close
                return
            if opcode == 9:  # ping -> pong
                conn.sendall(b"\x8a\x00")
                continue
            if opcode not in (1, 2):
                continue
            with lock:
                peers = list(rooms.get(room, ()))
            for peer in peers:
                if peer is conn:
                    continue
                try:
                    send_frame(peer, payload)
                except OSError:
                    pass
    except (ConnectionError, OSError):
        pass
    finally:
        if room:
            with lock:
                rooms.get(room, set()).discard(conn)
        conn.close()


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 24598
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("127.0.0.1", port))
    server.listen(16)
    print(f"relay stand-in on 127.0.0.1:{port}", flush=True)
    while True:
        conn, _ = server.accept()
        threading.Thread(target=handle, args=(conn,),
                         daemon=True).start()


if __name__ == "__main__":
    main()
