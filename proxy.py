import socket, sys, _thread
def pipe(src, dst):
    try:
        while True:
            d = src.recv(4096)
            if not d:
                break
            dst.sendall(d)
    except:
        pass
    finally:
        (src.close(), dst.close())
def handle(c):
    try:
        req = c.recv(4096).decode('utf-8', errors='ignore')
        if not req:
            return
        line = req.split('\r\n')[0]
        method, url, _ = line.split(' ')
        if method == 'CONNECT':
            host, port = url.split(':')
            s = socket.create_connection((host, int(port)))
            c.sendall(b'HTTP/1.1 200 Connection Established\r\n\r\n')
            _thread.start_new_thread(pipe, (c, s))
            pipe(s, c)
    except:
        pass
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(('127.0.0.1', 7890))
s.listen(50)
print('python proxy startup in 127.0.0.1:7890')
while True:
    try:
        c, _ = s.accept(); _thread.start_new_thread(handle, (c,))
    except KeyboardInterrupt:
        break
