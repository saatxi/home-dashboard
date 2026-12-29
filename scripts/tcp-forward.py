#!/usr/bin/env python3
"""Reenviador TCP cru: 127.0.0.1:<port local> -> <amfitrió>:<port>. El fa servir scripts/ha-tunnel.sh.

És TCP i no un proxy HTTP a propòsit: Home Assistant rebutja les capçaleres X-Forwarded-For
d'un proxy que no té declarat, i els WebSockets passen sense tractament especial.

Ús: tcp-forward.py <port local> <amfitrió> <port>
"""
import asyncio
import sys

CONNECT_TIMEOUT = 10


async def pipe(reader, writer):
    try:
        while data := await reader.read(65536):
            writer.write(data)
            await writer.drain()
        # Tancament a mitges: l'altre sentit encara pot tenir dades pendents
        if writer.can_write_eof():
            writer.write_eof()
    except OSError:
        writer.close()


async def main(local_port, host, port):
    async def handle(reader, writer):
        try:
            up_reader, up_writer = await asyncio.wait_for(asyncio.open_connection(host, port), CONNECT_TIMEOUT)
        except (OSError, asyncio.TimeoutError) as e:
            print(f"No es pot connectar a {host}:{port}: {e!r}", file=sys.stderr, flush=True)
            writer.close()
            return
        try:
            await asyncio.gather(pipe(reader, up_writer), pipe(up_reader, writer))
        finally:
            up_writer.close()
            writer.close()

    server = await asyncio.start_server(handle, "127.0.0.1", local_port)
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    try:
        asyncio.run(main(int(sys.argv[1]), sys.argv[2], int(sys.argv[3])))
    except KeyboardInterrupt:
        pass
    except OSError as e:
        sys.exit(f"No es pot escoltar a 127.0.0.1:{sys.argv[1]}: {e}")
