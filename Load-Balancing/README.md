# Overleef de crash

Workshop load balancing: een website op drie webservers met HAProxy ervoor, in Docker Compose. Je bouwt hem, je sloopt hem, en je zorgt dat hij blijft draaien.

## Kies je track

| Track | Voor wie | Start hier |
| --- | --- | --- |
| **A: zelf uitzoeken** | Je hebt Docker al eens gebruikt en zoekt dingen graag zelf op. Je krijgt eisen en hints. | [track-a/OPDRACHT.md](track-a/OPDRACHT.md) |
| **B: stap voor stap** | Je wilt een duidelijke handleiding. Het meeste staat klaar, jij vult de gaten in. | [track-b/HANDLEIDING.md](track-b/HANDLEIDING.md) |

Twijfel je? Kies B. Werk in tweetallen.

## Waar draai je het?

**Killercoda (hoofdroute).** Een gratis Linux-machine in je browser, je hoeft niks te installeren.

1. Ga naar <https://killercoda.com/playgrounds/scenario/ubuntu>.
2. Log in met GitHub, GitLab, Google of e-mail.
3. Wacht op de zwarte terminal en volg de handleiding van je track.

Een gratis sessie duurt een uur. Verlopen? Start een nieuwe en clone de repo opnieuw.

**GitHub Codespaces (plan B).** Lukt Killercoda niet, open dan deze repo in een Codespace. Docker staat er al op, de poorten 80 en 8404 worden vanzelf doorgezet.

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/JOUW-ORG/overleef-de-crash)

Uitleg staat onderaan de [handleiding van Track B](track-b/HANDLEIDING.md#plan-b-github-codespaces).

## Wat zit er in de repo

```
track-a/      lege map met de opdracht en de bewaker, voor wie alles zelf bouwt
track-b/      starterpakket met TODO's en de stap-voor-stap handleiding
oplossing/    werkende versie (komt aan het eind van de workshop online)
.devcontainer configuratie voor GitHub Codespaces
```

De site draait op poort 80, de statspagina van HAProxy op poort 8404.
