import asyncio,os,uuid,json
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
UUID=uuid.UUID(os.environ['APP_UUID']).bytes
async def probe(cc):
    async with connect(f'ws://127.0.0.1:{os.environ.get("PORT","10000")}/ch/{cc}',max_size=None) as ws:
        host=b'ip-api.com'
        hdr=bytes([0])+UUID+bytes([0,1])+ (80).to_bytes(2,'big')+bytes([2,len(host)])+host
        await ws.send(hdr+b'GET /json?fields=countryCode,isp,proxy,hosting HTTP/1.0\r\nHost: ip-api.com\r\n\r\n')
        data=b''
        try:
            while b'\r\n\r\n' not in data or len(data)<400:
                data+=await asyncio.wait_for(ws.recv(),15)
                if b'}' in data: break
        except Exception as e:
            return {'cc':cc,'error':str(e),'raw':data[-200:].decode('utf-8','replace')}
        body=data.split(b'\r\n\r\n',1)[-1]
        # strip vless resp header if present in first bytes
        i=body.find(b'{')
        try: return {'cc':cc,**json.loads(body[i:body.rfind(b'}')+1])}
        except Exception: return {'cc':cc,'raw':data[-300:].decode('utf-8','replace')}
from http.server import BaseHTTPRequestHandler,HTTPServer
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        cc=self.path.strip('/').split('/')[-1]
        r=asyncio.run(probe(cc))
        b=json.dumps(r).encode()
        self.send_response(200); self.send_header('Content-Type','application/json'); self.send_header('Content-Length',str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self,*a): pass
HTTPServer(('127.0.0.1',18080),H).serve_forever()
