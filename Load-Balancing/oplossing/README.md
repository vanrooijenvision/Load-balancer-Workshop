# Oplossing

Werkende versie van de workshop: drie nginx-webservers met HAProxy ervoor, roundrobin, en health checks die een dode server binnen een paar seconden uit de rotatie halen.

```bash
cd oplossing
docker compose up -d
bash bewaker.sh          # in een tweede terminal
docker stop web2         # bewaker blijft 200 geven
docker start web2        # na twee goede checks doet web2 weer mee
```

Site op poort 80, statspagina op poort 8404.

## Wat er in haproxy.cfg staat

- `frontend website`: luistert in de container op 8080. Het HAProxy-image draait niet als root en mag poort 80 niet openen, daarom mapt de compose file `80:8080`.
- `backend webservers`: `balance roundrobin` en een server-regel per webserver.
- `option httpchk GET /` en `http-check expect status 200`: de health check vraagt de homepage op en verwacht een 200.
- `default-server inter 2s fall 2 rise 2`: elke 2 seconden checken, 2 keer fout is DOWN, 2 keer goed is weer UP.
- `resolvers docker` en `init-addr libc,none`: HAProxy zoekt servers op via de DNS van Docker en crasht niet als een server bij het opstarten nog niet bestaat.

## Vierde server

Haal in `docker-compose.yml` en `haproxy/haproxy.cfg` de `#` weg bij web4, en dan:

```bash
docker compose up -d web4
docker kill -s HUP haproxy   # config herladen zonder downtime
```
