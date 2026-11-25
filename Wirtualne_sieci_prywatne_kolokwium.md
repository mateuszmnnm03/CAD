# Wirtualne sieci prywatne — przygotowanie do kolokwium praktycznego

**Cisco IOS · NAT/PAT · GRE · IPsec · VPDN/L2TP · OSPF · BGP · RADIUS**

Skrypt do samodzielnej nauki na podstawie pięciu dostarczonych instrukcji laboratoryjnych AGH. Celem jest umiejętność odtworzenia konfiguracji od zera, dostosowania jej do innej adresacji i znalezienia błędu bez zgadywania.

## Spis treści

1. [Podstawy Cisco IOS, adresacja i routing](#1-podstawy-cisco-ios-adresacja-i-routing)
2. [ACL — filtrowanie i selekcja ruchu](#2-acl--filtrowanie-i-selekcja-ruchu)
3. [Lab 1 — NAT, PAT, GRE, SPAN](#3-lab-1--nat-pat-gre-span)
4. [Lab 2 — IPsec site-to-site](#4-lab-2--ipsec-site-to-site)
5. [Lab 3 — VPDN, L2TP, IPsec, RADIUS, DNS](#5-lab-3--vpdn-l2tp-ipsec-radius-dns)
6. [OSPF — routing wewnątrz AS](#6-ospf--routing-wewnątrz-as)
7. [BGP 1 — podstawy i non-transit AS](#7-bgp-1--podstawy-i-non-transit-as)
8. [BGP 2 — BGP z PAT oraz redundancja](#8-bgp-2--bgp-z-pat-oraz-redundancja)
9. [Zadania łączone i egzamin próbny](#9-zadania-łączone-i-egzamin-próbny)
10. [Ściąga i diagnostyka](#10-ściąga-i-diagnostyka)
11. [Pytania kontrolne i plan nauki](#11-pytania-kontrolne-i-plan-nauki)
12. [Materiały źródłowe i założenia](#12-materiały-źródłowe-i-założenia)

> **Jak czytać:** bloki `text` zawierają komendy IOS, chyba że oznaczono je jako Windows/Linux. `!` oznacza komentarz. Konfiguracje poszczególnych scenariuszy są niezależne — nie wklejaj wszystkich do jednego routera. Nazwy portów sprawdzaj poleceniem `show ip interface brief`. Adresy uzupełnione przeze mnie są przykładowe, a nie obowiązkowe. Komendy pochodzące bezpośrednio ze slajdów są odróżnione od uzupełnień i wariantów.
>
> Materiały wykorzystują starsze IOS oraz historyczne algorytmy (DES, 3DES, SHA-1, DH 2/5, IKEv1). Uczymy się ich dla stanowiska laboratoryjnego, nie jako zaleceń dla nowej infrastruktury produkcyjnej. Nie mam dostępu do fizycznych routerów, więc konfiguracje nie są przetestowane na konkretnym obrazie IOS. W razie różnic składni korzystaj z `?`.

## 0. Mapa całego przedmiotu — po co to wszystko?

Wyobraź sobie dwie siedziby firmy i Internet między nimi. Każda ma prywatną sieć. Firma chce korzystać z Internetu, komunikować oddziały, pozwolić pracownikowi z domu na dostęp do zasobów i mieć dwa niezależne łącza do operatora.

| Mechanizm | Problem, który rozwiązuje | Czego sam nie zapewnia |
|---|---|---|
| Routing statyczny | Wskazuje, dokąd wysłać pakiet | Automatycznej wymiany tras |
| OSPF | Wymienia trasy wewnątrz organizacji | Polityki między AS |
| BGP | Wymienia prefiksy między AS i realizuje politykę tras | Szyfrowania |
| NAT/PAT | Tłumaczy adresy/porty | Szyfrowania ani pełnego firewalla |
| ACL | Wybiera albo filtruje ruch | Śledzenia stanu połączeń w zwykłej ACL |
| GRE | Przenosi pakiety przez wirtualne łącze | Poufności, integralności i uwierzytelniania |
| IPsec | Chroni ruch IP | Sam w sobie nie rozgłasza tras |
| L2TP/PPP | Tworzy zdalną sesję klienta i konfiguruje parametry IP | Szyfrowania danych przez samo L2TP |
| VPDN | Mechanizm obsługi zdalnych sesji dial-in na IOS | Samo włączenie nie zabezpiecza sesji |
| RADIUS | Centralne uwierzytelnianie i rozliczanie sesji | Szyfrowania tunelu VPN |
| DNS | Zamienia nazwy na adresy IP | Łączności IP |
| SPAN | Kopiuje ruch do analizy | Blokowania lub szyfrowania |

**Najważniejsza zasada:** najpierw musi działać transport IP (underlay), potem budujesz tunel (overlay), następnie routing i politykę nad tunelem. Ping to test osiągalności, nie dowód szyfrowania. Dowód szyfrowania to m.in. rosnące liczniki IPsec i obserwacja ESP na zewnętrznym łączu.

---

## 1. Podstawy Cisco IOS, adresacja i routing

### 1.1. Tryby CLI

```text
Router> enable
Router# configure terminal
Router(config)# hostname R1
R1(config)# interface FastEthernet0/0
R1(config-if)# ip address 10.0.1.1 255.255.255.0
R1(config-if)# no shutdown
R1(config-if)# exit
R1(config)# end
R1# show ip interface brief
R1# copy running-config startup-config
```

- `>` — user EXEC, ograniczony dostęp.
- `#` — privileged EXEC, diagnostyka i operacje administracyjne.
- `(config)#` — konfiguracja globalna.
- `(config-if)#`, `(config-router)#`, `(config-route-map)#` — konteksty podkonfiguracji.
- `exit` — jeden poziom wyżej, `end` — powrót do EXEC. W konfiguracji `do show ...` pozwala wykonać polecenie diagnostyczne.
- `no <polecenie>` — usuwa lub wyłącza daną konfigurację.
- `shutdown` / `no shutdown` — administracyjne wyłączenie / włączenie interfejsu.
- `?`, Tab, strzałka w górę — pomoc, uzupełnienie i historia. Skróty: `conf t`, `sh ip int br`, `int fa0/0`.
- `running-config` to aktywna konfiguracja, `startup-config` to konfiguracja odczytywana przy starcie.

### 1.2. Adres IP, maska, wildcard

Adres IPv4 ma 32 bity. Maska określa część sieciową, reszta to część hosta. W typowych podsieciach adres z samymi zerami w części hosta to adres sieci, z samymi jedynkami — broadcast. `/31` i `/32` są przypadkami szczególnymi.

| CIDR | Maska | Wildcard | Liczba adresów | Typowa liczba hostów |
|---|---|---|---:|---:|
| /16 | 255.255.0.0 | 0.0.255.255 | 65536 | 65534 |
| /22 | 255.255.252.0 | 0.0.3.255 | 1024 | 1022 |
| /23 | 255.255.254.0 | 0.0.1.255 | 512 | 510 |
| /24 | 255.255.255.0 | 0.0.0.255 | 256 | 254 |
| /25 | 255.255.255.128 | 0.0.0.127 | 128 | 126 |
| /26 | 255.255.255.192 | 0.0.0.63 | 64 | 62 |
| /27 | 255.255.255.224 | 0.0.0.31 | 32 | 30 |
| /28 | 255.255.255.240 | 0.0.0.15 | 16 | 14 |
| /29 | 255.255.255.248 | 0.0.0.7 | 8 | 6 |
| /30 | 255.255.255.252 | 0.0.0.3 | 4 | 2 |
| /32 | 255.255.255.255 | 0.0.0.0 | 1 | pojedynczy adres |

Wildcard = `255.255.255.255 - maska` (dla ciągłych masek). W ACL i `network` OSPF: bit 0 musi się zgadzać, bit 1 jest ignorowany.

**Przykłady z laboratoriów:**

- `150.0.0.0/30`: sieć `.0`, R1 `.1`, R2 `.2`, broadcast `.3`.
- `150.0.0.4/30`: sieć `.4`, R2 `.5`, R3 `.6`, broadcast `.7`.
- `200.0.0.224/29`: sieć `.224`, hosty `.225–.230`, broadcast `.231`.
- `172.20.100.0/22`: obejmuje 172.20.100.0–172.20.103.255. Cztery pełne /24.
- `192.168.0.0 0.0.1.255`: dopasowuje adresy od 192.168.0.0 do 192.168.1.255.

**Uważaj na różne składnie:**

```text
ip address 10.0.1.1 255.255.255.0           ! maska
ip route 10.0.2.0 255.255.255.0 200.0.0.2    ! maska
access-list 1 permit 10.0.1.0 0.0.0.255      ! wildcard
network 10.0.1.0 0.0.0.255 area 0            ! OSPF wildcard
network 10.0.1.0 mask 255.255.255.0          ! BGP maska
crypto isakmp key KLUCZ address 150.0.0.0 255.0.0.0 ! maska, nie wildcard
```

Prywatne zakresy IPv4: 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16. W laboratoriach używamy też adresów globalnych w izolowanej topologii symulującej Internet.

### 1.3. Jak router wybiera drogę?

Router sprawdza docelowy IP w tablicy routingu. **Longest prefix match:** bardziej szczegółowy prefiks wygrywa niezależnie od AD. Dla tego samego prefiksu router porównuje administrative distance (AD), a w ramach danego protokołu jego reguły/metrykę.

| Źródło trasy | Typowy AD IOS | Oznaczenie |
|---|---:|---|
| Sieć bezpośrednio podłączona | 0 | C (L = własny adres /32 na nowszych IOS) |
| Statyczna | 1 | S |
| eBGP | 20 | B |
| OSPF | 110 | O |
| iBGP | 200 | B |

Przykład: `/30` przez Tunnel0 wygrywa z `/16` przez R2. Jeżeli są dwie trasy `/30`, wtedy ma znaczenie AD. Nie myl AD z kosztem OSPF ani atrybutami BGP.

```text
ip route 10.0.2.0 255.255.255.0 200.0.0.2
ip route 0.0.0.0 0.0.0.0 200.0.0.2
ip route 0.0.0.0 0.0.0.0 200.0.0.3 200
show ip route
show ip route 10.0.2.5
```

Pierwsza trasa wskazuje konkretną podsieć przez next hop. Druga to trasa domyślna (`0.0.0.0/0`). Trzecia to floating static route: zapasowa, AD 200, działa po usunięciu lepszej trasy o tym samym prefiksie. Nie wykrywa sama awarii w odległej sieci, jeśli lokalna trasa pozostaje osiągalna — do tego przydaje się IP SLA/track lub routing dynamiczny.

Na Ethernet preferuj next hop lub interfejs + next hop, zamiast samego interfejsu fizycznego. Na tunelu point-to-point można wskazać sam Tunnel0.

**Droga powrotna:** PC1 może wysyłać pakiety do PC2, ale bez trasy z PC2 do PC1 ping się nie powiedzie. Zawsze sprawdzaj oba kierunki.

### 1.4. Interfejsy i testy

```text
show ip interface brief
show interfaces serial0/0
show controllers serial 0/0
show cdp neighbors detail
show ip route
show arp
ping 150.0.0.2
ping 150.0.0.2 source 10.0.1.1
traceroute 150.0.0.2
```

Jeżeli skrócona składnia `ping ... source ...` nie działa, uruchom `ping` bez parametrów i użyj extended commands. Źródło ma znaczenie szczególnie przy ACL i IPsec. Na Windows: `ipconfig /all`, `route print`, `ping -t IP`, `tracert IP`, `nslookup nazwa IP_DNS`.

| Stan interfejsu | Interpretacja |
|---|---|
| up/up | Warstwy fizyczna i łącza aktywne; nie gwarantuje routingu |
| administratively down/down | Brakuje `no shutdown` |
| down/down | Problem fizyczny, sąsiad, kabel lub port |
| up/down | Problem warstwy łącza, np. enkapsulacja/clocking |

Na laboratoryjnym łączu szeregowym DCE może wymagać `clock rate 64000` w trybie interfejsu; nie ustawiaj na DTE. Obie strony muszą mieć zgodną enkapsulację (np. HDLC lub PPP).

Loopback: wirtualny interfejs niezależny od konkretnego kabla. Często służy jako stabilny adres routera.

```text
interface Loopback0
 ip address 10.0.0.1 255.255.255.255
exit
```

---

## 2. ACL — filtrowanie i selekcja ruchu

ACL (Access Control List) jest uporządkowaną listą reguł. Pierwsza pasująca reguła rozstrzyga; na końcu jest niejawne `deny`. Znaczenie `permit` zależy od tego, gdzie lista została użyta.

| ACL wykorzystana w | `permit` | `deny` |
|---|---|---|
| `ip access-group` | Przepuść pakiet | Odrzuć pakiet |
| `ip nat inside source list` | Zakwalifikuj do NAT | Nie tłumacz tą regułą |
| `crypto map ... match address` | Zakwalifikuj do IPsec | Nie szyfruj tą mapą (nie jest to sam firewall) |
| BGP `distribute-list` | Zezwól na prefiks | Odfiltruj prefiks |
| `route-map ... match ip address` | Dopasuj warunek | Nie dopasowuj tej reguły; sprawdzane mogą być kolejne sekwencje |

### 2.1. Standard i extended

Standardowa ACL (np. 1–99) bada adres źródłowy pakietu; w kontekście BGP dystrybucji tras porównuje adres prefiksu. Rozszerzona (np. 100–199) może sprawdzać protokół, źródło, cel i porty.

```text
access-list 1 permit 10.0.1.0 0.0.0.255
access-list 100 permit tcp host 10.0.1.2 host 10.0.2.2 eq 80
access-list 100 permit icmp any any
access-list 100 deny ip any any
interface fa0/1
 ip access-group 100 in
```

`host 10.0.1.2` = `10.0.1.2 0.0.0.0`. `any` = `0.0.0.0 255.255.255.255`. `eq 80` tutaj to port docelowy. `in` — pakiety wpływające do routera przez dany interfejs; `out` — wychodzące przez niego.

### 2.2. Edycja i sprawdzanie

```text
show access-lists
show ip access-lists 100
show ip interface fa0/1
configure terminal
ip access-list extended TEST
 10 deny ip any 10.0.1.0 0.0.0.255
 20 permit ip any any
exit
interface fa0/1
 ip access-group TEST in
exit
ip access-list extended TEST
 5 permit icmp host 200.0.0.2 host 10.0.1.1
 no 10
exit
```

Reguła 5 jest przed 20. Starszy IOS może nie obsługiwać wszystkich metod edycji sekwencji. `no access-list 100` usuwa całą numerowaną listę — uważaj na chwilowy efekt i na użycie tej ACL w innych mechanizmach. Zamiast stosować tę samą ACL do wszystkich celów, twórz odrębne listy.

---

## 3. Lab 1 — NAT, PAT, GRE, SPAN

Źródło: `vpn_inf1920_lab01_nat_gre_v1.0.pdf`, s. 1–3. Topologia z instrukcji: dwa routery, dwie sieci prywatne i wspólna sieć publiczna z dodatkowym PC do obserwowania ruchu.

### 3.1. NAT vs PAT

NAT (Network Address Translation) zmienia adres IP w nagłówku pakietu. PAT (Port Address Translation, NAT overload) umożliwia wielu hostom współdzielenie jednego lub kilku adresów globalnych dzięki rozróżnianiu połączeń portami (dla ICMP także identyfikatorami).

- Static NAT: stałe odwzorowanie jednego adresu na drugi, 1:1.
- Dynamic NAT: tymczasowy przydział adresu z puli, zwykle 1:1 podczas aktywnego mapowania.
- PAT: wielu klientów, jeden/kilka adresów globalnych; tłumaczenie portów w razie potrzeby.
- Port forwarding: stałe odwzorowanie konkretnego portu na adres i port wewnętrzny.

Przykład pakietów (porty jedynie ilustracyjne):

```text
10.0.1.2:50000  -> 200.0.0.99:443  (przed NAT)
200.0.0.1:50000 -> 200.0.0.99:443  (po NAT)
10.0.1.3:50000  -> 200.0.0.99:443  (inny host)
200.0.0.1:50001 -> 200.0.0.99:443  (po PAT)
```

Router pamięta translację, więc odpowiedź wraca do właściwego hosta. NAT nie rozwiązuje problemu tras ani nie daje kryptograficznej ochrony.

| Termin IOS | Znaczenie (dla powyższego przykładu) |
|---|---|
| Inside local | Rzeczywisty adres wewnętrznego hosta: 10.0.1.2 |
| Inside global | Adres hosta widziany na zewnątrz: 200.0.0.1 |
| Outside local | Adres zewnętrznego hosta widziany wewnątrz: 200.0.0.99 |
| Outside global | Rzeczywisty adres zewnętrznego hosta: 200.0.0.99 |

### 3.2. Topologia i adresacja

```text
PC-L             R-L                    R-P             PC-P
10.0.1.2 --- fa0/0 .1                 .1 fa0/0 --- 10.0.2.2
                 fa0/1 200.0.0.1 -- 200.0.0.2 fa0/1
                         |   SWITCH   |
                        PC-OBS 200.0.0.99
                  Tunnel0 .1 ........ .2
                         10.0.42.0/24
```

Wszystkie podsieci w tej topologii mają /24. Adres PC-OBS oraz adresy LAN hostów są dobrane przykładowo. Bramy PC-L i PC-P odpowiednio 10.0.1.1, 10.0.2.1. PC-OBS do testu zwykłego ruchu może użyć adresu 200.0.0.99/24; brama nie jest potrzebna do pingów w jego lokalnym segmencie.

### 3.3. Pełna konfiguracja PAT

**Lewy router (zgodny z labem, uzupełniona adresacja):**

```text
conf t
hostname R-L
interface fa0/0
 ip address 10.0.1.1 255.255.255.0
 ip nat inside
 no shutdown
exit
interface fa0/1
 ip address 200.0.0.1 255.255.255.0
 ip nat outside
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 200.0.0.2
access-list 1 permit 10.0.1.0 0.0.0.255
ip nat inside source list 1 interface fa0/1 overload
end
```

**Prawy router — analogicznie:**

```text
conf t
hostname R-P
interface fa0/0
 ip address 10.0.2.1 255.255.255.0
 ip nat inside
 no shutdown
exit
interface fa0/1
 ip address 200.0.0.2 255.255.255.0
 ip nat outside
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 200.0.0.1
access-list 1 permit 10.0.2.0 0.0.0.255
ip nat inside source list 1 interface fa0/1 overload
end
```

`ip nat inside/outside` oznacza stronę granicy translacji; `list 1` wybiera źródła; `interface fa0/1` wykorzystuje aktualny adres interfejsu jako inside global; `overload` włącza PAT. `ip route` tworzy trasę, NAT nie.

Dwie wzajemne trasy domyślne są zgodne z ideą prostej topologii labu, ale dla nieznanych sieci mogą utworzyć pętlę (TTL ostatecznie wygaśnie). Nie jest to prawdziwy model Internetu. Do testu PAT użyj PC-OBS lub zewnętrznej usługi, nie zakładaj automatycznej osiągalności wszystkich adresów.

```text
show ip nat translations
show ip nat statistics
show access-lists 1
clear ip nat translation *
```

`clear` usuwa dynamiczne mapowania, przerywa aktywne sesje; używaj w laboratorium w razie potrzeby. Ping z PC-L do 200.0.0.99 powinien pokazać translację ICMP. Ping z routera może nie przejść ścieżką inside→outside i nie dać oczekiwanego wpisu NAT.

### 3.4. GRE — Generic Routing Encapsulation

GRE kapsułkuje oryginalny pakiet wewnątrz nowego pakietu IP. Zewnętrzne routery widzą adresy końców tunelu, ale bez IPsec mogą również odczytać zawartość. GRE to protokół IP **47**, a nie port TCP/UDP 47.

```text
Pakiet oryginalny: [IP 10.0.1.2 -> 10.0.2.2][ICMP]
Po GRE:            [IP 200.0.0.1 -> 200.0.0.2][GRE][oryginalny pakiet]
```

Underlay: fizyczna sieć 200.0.0.0/24. Overlay: 10.0.42.0/24. Adres `tunnel destination` to **zewnętrzny** adres routera, a nie jego LAN ani adres drugiego końca Tunnel0.

**R-L:**

```text
conf t
interface Tunnel0
 tunnel mode gre ip
 tunnel source fa0/1
 tunnel destination 200.0.0.2
 ip address 10.0.42.1 255.255.255.0
 no shutdown
exit
ip route 10.0.2.0 255.255.255.0 Tunnel0
end
```

**R-P:**

```text
conf t
interface Tunnel0
 tunnel mode gre ip
 tunnel source fa0/1
 tunnel destination 200.0.0.1
 ip address 10.0.42.2 255.255.255.0
 no shutdown
exit
ip route 10.0.1.0 255.255.255.0 Tunnel0
end
```

Trasy do LAN przez Tunnel0 są uzupełnieniem instrukcji. Bez nich ping tunelowy może działać, ale ruch hostów niekoniecznie trafi do tunelu. W tym układzie Tunnel0 nie jest oznaczony jako NAT outside, więc klasyczne inside→outside PAT nie powinno tłumaczyć wewnętrznych pakietów idących przez tunel. Sprawdź to licznikami i przechwyceniem ruchu.

```text
show interface Tunnel0
show ip route 10.0.2.2
ping 10.0.42.2 source 10.0.42.1
```

GRE może przenosić multicast (OSPF) i unicast. Status up/up nie dowodzi, że zdalny koniec działa — zwykły GRE bez mechanizmu keepalive może pokazywać up mimo braku odpowiedzi peer. Nie dopuść do rekurencji: droga do `tunnel destination` musi prowadzić przez underlay, nie przez ten sam tunel. Kapsułkowanie zmniejsza efektywne MTU (np. GRE/IPv4 bez opcji narzuca 24 bajty). Gdy małe pingi działają, a duże pakiety nie, sprawdź MTU, DF i ewentualnie MSS.

### 3.5. SPAN — przechwytywanie na switchu

Zgodnie ze slajdem 2, port routera jest kopiowany na port PC z Wiresharkiem:

```text
conf t
monitor session 1 source interface fa0/17 both
monitor session 1 destination interface fa0/24
end
show monitor session 1
```

`both` to oba kierunki, `rx` tylko odbiór switcha, `tx` tylko nadawanie. Port docelowy SPAN jest portem monitoringu, nie zakładaj, że nadal działa jak zwykły port hosta. Najlepiej użyć osobnego PC/portu lub oddzielnego interfejsu do obserwacji.

Filtry wyświetlania Wireshark: `gre`, `icmp`, `ip.proto == 47`, `esp`, `isakmp`, `udp.port == 500`, `udp.port == 4500`, `tcp.port == 179`. Przechwytuj na stanowisku laboratoryjnym zgodnie z uprawnieniami. Po testach `no monitor session 1`.

### 3.6. Port forwarding i firewall z labu

Na R-L:

```text
ip nat inside source static tcp 10.0.1.2 80 200.0.0.1 8088 extendable
```

Klient w sieci publicznej łączy się z `http://200.0.0.1:8088`; router kieruje go do 10.0.1.2:80. Potrzebny jest uruchomiony serwer HTTP i odpowiedni firewall. `extendable` umożliwia pewne rozszerzone/rozróżnialne mapowania statyczne; nie otwiera automatycznie firewalli hosta.

ACL ze s. 3, dokładnie w roli filtra wejściowego:

```text
access-list 100 deny ip 10.0.1.0 0.0.0.255 any
access-list 100 permit gre host 200.0.0.2 host 200.0.0.1
access-list 100 deny gre any any
access-list 100 permit ip any any
interface fa0/1
 ip access-group 100 in
```

1. Odrzuć pakiety z publicznego łącza podszywające się pod źródła LAN lewego routera.
2. Zezwól na GRE wyłącznie od wskazanego partnera do naszego adresu.
3. Odrzuć inny GRE.
4. Przepuść pozostały IP — dlatego instrukcja nazywa ten firewall niepełnym. Nie blokuje np. wszystkich niezamówionych połączeń TCP.

**Co umieć bez notatek:** zbudować PAT na obu routerach, tunel z adresami overlay, trasę do drugiego LAN, port forwarding i poprawny kierunek ACL; pokazać w przechwyceniu różnicę między normalnym IP i GRE.

---

## 4. Lab 2 — IPsec site-to-site

Źródło: `vpn_inf2526_lab02-IPSec-site_to_site.pdf`, s. 1–8, slajdy 1–15. Dwa różne sposoby realizacji tego samego celu: bezpieczne połączenie dwóch sieci. Nie mieszaj tych wariantów w jednej konfiguracji.

### 4.1. Teoria IPsec, IKE, SA

IPsec to rodzina protokołów bezpieczeństwa warstwy sieciowej. ESP (Encapsulating Security Payload, IP protocol 50) zapewnia poufność i, zależnie od transformacji, integralność, uwierzytelnienie źródła i ochronę przed powtórzeniami. AH (Authentication Header, IP protocol 51) zapewnia integralność i uwierzytelnienie, ale nie szyfruje; jest problematyczny przy NAT, bo chroni także wybrane pola nagłówka IP. W labach stosujemy ESP.

IKE (Internet Key Exchange) ustala klucze oraz parametry bezpieczeństwa. Polecenia `crypto isakmp` dotyczą IKEv1; ISAKMP jest szkieletem zarządzania SA. Nie jest to protokół szyfrowania danych użytkownika.

**Dwie fazy IKEv1:**

1. Faza 1: negocjacja algorytmów, uwierzytelnienie peerów (np. PSK), wymiana Diffiego-Hellmana, powstanie IKE/ISAKMP SA. Kanał kontrolny jest chroniony.
2. Faza 2 (Quick Mode): uzgodnienie IPsec SA dla ruchu użytkownika, selektorów ruchu i transformacji ESP/AH. SA IPsec jest jednokierunkowa, więc typowo potrzebujemy osobnej inbound i outbound SA.

SA (Security Association) to uzgodniony kontekst: algorytmy, klucze, czas życia, identyfikator SPI itd. SPI umożliwia odbiorcy rozpoznanie właściwej SA. PFS (Perfect Forward Secrecy) może wymusić dodatkową wymianę DH dla fazy 2; nie jest wymagana w przykładach labu.

| Element | Rola | Przykładowe polecenie |
|---|---|---|
| Szyfrowanie IKE | Chroni negocjację | `encryption aes` |
| Hash IKE | Element integralności/uwierzytelnienia negocjacji | `hash sha` |
| PSK | Uwierzytelnia peerów | `authentication pre-share` |
| DH | Pozwala uzgodnić wspólny sekret bez jego przesyłania | `group 5` |
| Transform-set | Określa ochronę danych | `esp-aes esp-sha-hmac` |
| Crypto ACL | Wybiera ruch policy-based | `match address 177` |
| Crypto map | Łączy ACL, peer, transform-set; aktywowana na porcie | `crypto map POWIAZ` |
| IPsec profile | Łączy transform-set z tunelem/profilową konfiguracją | `tunnel protection ipsec profile SEC_PROF` |

IKE używa UDP 500, NAT Traversal (NAT-T) używa UDP 4500 i kapsułkuje ESP w UDP, gdy wykryty jest NAT. Bez NAT-T ESP to osobny protokół IP, nie port TCP/UDP 50. Obie strony potrzebują zgodnej propozycji parametrów, PSK i osiągalności. Numery polityk, nazw ACL, transform-setów i map mogą być różne lokalnie; znaczenie reguł i parametry muszą być zgodne.

### 4.2. Tunnel mode vs transport mode

```text
Oryginał:           [IP prywatny][TCP/UDP/ICMP][dane]
ESP tunnel:         [IP publiczny][ESP][zaszyfrowany: IP prywatny + dane][integralność*]
ESP transport:      [oryginalny IP][ESP][zaszyfrowany: payload IP][integralność*]
```

`*` Jeżeli wybrana transformacja zapewnia integralność. W trybie tunnel chronimy całe oryginalne IP i dodajemy nagłówek zewnętrzny. W transport nagłówek oryginalnego IP pozostaje widoczny, chronimy payload. Site-to-site zwykle tunnel mode; L2TP/IPsec w labie używa transport mode, ponieważ L2TP już zapewnia własną kapsułkę. GRE over IPsec może używać transport lub tunnel mode, ale w tym labie używamy domyślnego tunnel.

### 4.3. Adresacja dla obu wariantów

```text
PC1 ----- R1 ------------ R2 ------------ R3 ----- PC2
10.1.0.2  LAN .1    WAN .1  .2      .5  .6   LAN .1  10.2.0.2
10.1.0.0/30      150.0.0.0/30     150.0.0.4/30     10.2.0.0/30
```

| Urządzenie | Interfejs (przykład) | IP |
|---|---|---|
| R1 | fa0/0 LAN | 10.1.0.1/30 |
| R1 | s0/0 WAN | 150.0.0.1/30 |
| R2 | s0/0 do R1 | 150.0.0.2/30 |
| R2 | s0/1 do R3 | 150.0.0.5/30 |
| R3 | s0/0 WAN | 150.0.0.6/30 |
| R3 | fa0/0 LAN | 10.2.0.1/30 |
| PC1 | Ethernet | 10.1.0.2/30, GW 10.1.0.1 |
| PC2 | Ethernet | 10.2.0.2/30, GW 10.2.0.1 |

**R1 — baza:**

```text
conf t
interface fa0/0
 ip address 10.1.0.1 255.255.255.252
 no shutdown
exit
interface s0/0
 ip address 150.0.0.1 255.255.255.252
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 150.0.0.2
end
```

**R2 — baza:**

```text
conf t
interface s0/0
 ip address 150.0.0.2 255.255.255.252
 no shutdown
exit
interface s0/1
 ip address 150.0.0.5 255.255.255.252
 no shutdown
exit
ip route 10.1.0.0 255.255.0.0 150.0.0.1
ip route 10.2.0.0 255.255.0.0 150.0.0.6
end
```

**R3 — baza:**

```text
conf t
interface fa0/0
 ip address 10.2.0.1 255.255.255.252
 no shutdown
exit
interface s0/0
 ip address 150.0.0.6 255.255.255.252
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 150.0.0.5
end
```

R2 zgodnie z instrukcją ma szersze trasy /16, choć rzeczywiste LAN mają /30; to celowy element tego scenariusza, żeby ruch działał przed IPsec. Nie jest konieczny w typowym szyfrowanym overlay, gdzie R2 powinien znać tylko adresy publiczne. Przed szyfrowaniem sprawdź ping PC1→PC2 i ping między WAN. Nie usuwaj fizycznego routingu do peerów.

### 4.4. Scenariusz #1: policy-based IPsec (crypto map + ACL)

Na slajdach 2–5 IKE używa PSK, DH5, pozostawia domyślne szyfrowanie DES i hash SHA, a ESP ma tylko AES (bez osobnego HMAC). Poniższe polecenia odtwarzają ten wariant. Na innym IOS domyślne ustawienia mogą się różnić, więc sprawdź `show crypto isakmp policy` po obu stronach.

**R1 — kompletny dodatek do bazy:**

```text
conf t
crypto isakmp key agh_rulez address 150.0.0.6
crypto isakmp policy 100
 authentication pre-share
 group 5
exit
access-list 177 permit ip 10.1.0.0 0.0.0.3 10.2.0.0 0.0.0.3
crypto ipsec transform-set ZMIEL_MI_TO esp-aes
 mode tunnel
exit
crypto map POWIAZ 100 ipsec-isakmp
 match address 177
 set transform-set ZMIEL_MI_TO
 set peer 150.0.0.6
exit
interface s0/0
 crypto map POWIAZ
exit
end
```

**R3 — lustrzane odbicie:**

```text
conf t
crypto isakmp key agh_rulez address 150.0.0.1
crypto isakmp policy 100
 authentication pre-share
 group 5
exit
access-list 177 permit ip 10.2.0.0 0.0.0.3 10.1.0.0 0.0.0.3
crypto ipsec transform-set ZMIEL_MI_TO esp-aes
 mode tunnel
exit
crypto map POWIAZ 100 ipsec-isakmp
 match address 177
 set transform-set ZMIEL_MI_TO
 set peer 150.0.0.1
exit
interface s0/0
 crypto map POWIAZ
exit
end
```

- `crypto isakmp key ... address` — PSK dla zdalnego adresu peer.
- `policy 100` — priorytet IKE (niższa liczba = wyższy priorytet). Nie jest to identyfikator tunelu.
- ACL 177: ruch z lokalnego LAN do zdalnego LAN, niezależnie od portu.
- `esp-aes` — szyfrowanie ESP (tu bez osobnego uwierzytelniania HMAC; faza IKE nadal ma własną ochronę).
- `crypto map POWIAZ 100 ipsec-isakmp` — połączenie parametrów; 100 to numer wpisu mapy, niezależny od IKE policy 100.
- `set peer` — adres WAN drugiego końca.
- `crypto map POWIAZ` na s0/0 — bez tego mapa nie obsługuje wychodzącego ruchu z tego portu.

**Co dzieje się podczas pingu?** PC1 wysyła do PC2. R1 routuje do portu WAN, porównuje pakiet z ACL 177, dopasowuje i negocjuje IKE/IPsec, a następnie wysyła ESP do R3. R2 przekazuje po zewnętrznym IP. R3 dekapsuluje, routuje do PC2. Odpowiedź uruchamia ochronę w przeciwnym kierunku.

Crypto ACL na R3 nie może być kopią R1 — musi zamienić źródło z celem. Różne zakresy po obu stronach mogą uniemożliwić negocjację lub dać ograniczone selektory zależnie od IOS. Lab wprost każe zmienić ACL 177 i sprawdzić działanie. Po zmianie wyczyść SA, aby nie badać starego stanu. Zmieniaj tylko w izolowanej topologii.

### 4.5. Sprawdzanie IPsec i znaczenie liczników

```text
show crypto isakmp policy
show crypto isakmp sa
show crypto ipsec transform-set
show crypto map
show crypto ipsec sa
show crypto session
show access-lists 177
```

Po konfiguracji wywołaj ruch **PC1→PC2**. Pierwsze pakiety mogą zginąć podczas negocjacji. W IOS IKEv1 `QM_IDLE` zwykle oznacza gotową IKE SA po negocjacji, ale nadal sprawdzaj IPsec SA. Sam komunikat `Crypto tunnel is UP` nie dowodzi, że ruch użytkownika jest chroniony.

Przykład z labu (na R3):

```text
local ident  (10.2.0.0/255.255.255.252/0/0)
remote ident (10.1.0.0/255.255.255.252/0/0)
current_peer: 150.0.0.1:500
#pkts encaps: 3, #pkts encrypt: 3, #pkts digest: 0
#pkts decaps: 3, #pkts decrypt: 3, #pkts verify: 0
```

`encaps/encrypt` — ruch wychodzący zabezpieczony, `decaps/decrypt` — odebrany i odszyfrowany. `digest/verify` dotyczą integralności (tu 0 z uwagi na transformację bez HMAC). `local/remote ident` wskazują selektory, `local/remote crypto endpt` rzeczywiste adresy końców. `inbound esp sas` i `outbound esp sas` mają różne SPI.

```text
clear crypto isakmp sa
clear crypto sa
```

Dostępna składnia zależy od IOS (`clear crypto ?`); komendy resetują sesje i przerywają chwilowo ruch. Debug tylko w razie potrzeby, na labie:

```text
debug crypto isakmp
debug crypto ipsec
undebug all
```

Gdy łączysz się przez VTY, do wyświetlania logów może być potrzebne `terminal monitor`. Nie zostawiaj debugowania włączonego.

**Zadanie ze slajdu 8 — ochrona klucza w konfiguracji:**

```text
conf t
key config-key password-encrypt haslo8zn
password encryption aes
end
```

To mechanizm szyfrowania wspieranych sekretów przechowywanych przez IOS (type 6 na obsługiwanych wersjach), a nie zmiana algorytmu ESP/IKE. Nie myl z `service password-encryption` (słaba odwracalna obfuskacja type 7). Zależnie od IOS konieczne może być ponowne wprowadzenie istniejącego PSK; zweryfikuj `show running-config` bez ujawniania sekretu. Zachowaj klucz główny w bezpieczny sposób. W labie podane są przykładowe jawne hasła.

**Czy można przesyłać routing?** Policy-based IPsec bez dodatkowej kapsułki i bez interfejsu tunelowego nie tworzy logicznego łącza multicastowego potrzebnego do typowego sąsiedztwa OSPF. Nie oznacza to, że każdy pakiet protokołu routingu jest niemożliwy (np. unicast może być selekcjonowany); w tym labie praktyczne rozwiązanie to GRE/IPsec lub odpowiednie VTI.

### 4.6. Scenariusz #2: IPsec profile + Tunnel0 (GRE over IPsec / VTI)

Źródło: slajdy 9–14. Wybór ruchu odbywa się przez routing, nie osobną crypto ACL. Na slajdzie 12 `[tunnel mode ipsec ipv4]` w nawiasach to **opcjonalny wybór trybu** (nie wpisuj nawiasów). Wynik na slajdzie 13 pokazuje GRE/IP oraz selektory protokołu 47, czyli konkretnie GRE over IPsec. Wariant VTI ma inną kapsułkę i selektory, lecz podobną ideę routingu.

Jeżeli przechodzisz ze scenariusza #1, najprościej zacząć od czystej konfiguracji bazowej. Alternatywnie odłącz na obu końcach `no crypto map POWIAZ` w interfejsie s0/0, usuń zbędne wpisy i stare SA. Nie pozostawiaj nakładających się mechanizmów ochrony na tym samym ruchu.

**R1 — wariant GRE (jawnie wskazany tryb):**

```text
conf t
crypto isakmp key agh_rulez address 0.0.0.0 0.0.0.0
crypto isakmp policy 100
 authentication pre-share
 encryption aes
 group 5
exit
crypto ipsec transform-set MLYNEK2 esp-aes esp-sha-hmac
 mode tunnel
exit
crypto ipsec profile SEC_PROF
 set transform-set MLYNEK2
exit
interface Tunnel0
 ip address 10.3.0.1 255.255.255.252
 tunnel source s0/0
 tunnel destination 150.0.0.6
 tunnel mode gre ip
 tunnel protection ipsec profile SEC_PROF
 no shutdown
exit
ip route 10.2.0.0 255.255.255.252 Tunnel0
end
```

**R3:**

```text
conf t
crypto isakmp key agh_rulez address 150.0.0.0 255.0.0.0
crypto isakmp policy 100
 authentication pre-share
 encryption aes
 group 5
exit
crypto ipsec transform-set MLYNEK2 esp-aes esp-sha-hmac
 mode tunnel
exit
crypto ipsec profile SEC_PROF
 set transform-set MLYNEK2
exit
interface Tunnel0
 ip address 10.3.0.2 255.255.255.252
 tunnel source s0/0
 tunnel destination 150.0.0.1
 tunnel mode gre ip
 tunnel protection ipsec profile SEC_PROF
 no shutdown
exit
ip route 10.1.0.0 255.255.255.252 Tunnel0
end
```

PSK z `0.0.0.0 0.0.0.0` dopasuje wszystkich peerów, a `150.0.0.0 255.0.0.0` to zakres /8. Pokazują, że zakresy dopasowania kluczy nie muszą być identyczne po obu stronach. To **maska sieci**, nie wildcard. Dla znanych peerów bezpieczniejszy jest konkretny IP, jak w #1. `esp-sha-hmac` dodaje integralność/uwierzytelnienie ESP. Adresy 10.3.0.1 i .2 to logiczne końce overlay.

Na slajdzie 14 użyto trasy do `10.2.0.0 255.255.255.0 tunnel0`, choć PC2 jest w /30. /24 również obejmuje ten host; tutaj daję precyzyjną trasę /30 i symetryczną powrotną. Wybieraj maskę według faktycznej adresacji zadania.

**Dlaczego ping działa, choć `#pkts encrypt = 0`?** Bez tras do LAN przez Tunnel0 pakiet może pojechać jawną drogą R1→R2→R3 dzięki bazowym trasom. Włączenie profilu nie przekierowuje całego ruchu automatycznie. To główna pułapka tego labu.

```text
show interface Tunnel0
show ip route 10.2.0.2
ping 10.3.0.2 source 10.3.0.1
show crypto ipsec sa
```

GRE/IP: w `show crypto ipsec sa` identyfikatory będą zwykle publicznymi /32 i protokołem 47, jak w instrukcji. Wcześniej #1 identyfikatory były prywatnymi podsieciami. Obserwuj ESP na łączu publicznym, nie na interfejsie LAN.

**Alternatywa VTI (Virtual Tunnel Interface):** na wspieranym IOS wybierz `tunnel mode ipsec ipv4` zamiast `tunnel mode gre ip` na obu końcach. Pozostaw profil z tunnel mode i routing przez Tunnel0. VTI przenosi ruch IP bez dodatkowego GRE. Nie oczekuj wtedy `GRE/IP` ani selektora protokołu 47. Wsparcie multicastu/OSPF i inne szczegóły zależą od platformy. Po zmianie trybu testuj od początku.

### 4.7. Rozszerzenie: drugi router tranzytowy, floating route, loopbacki

Źródło: slajd 15. Idea: jeżeli fizyczne łącze przez R2 padnie, droga przez R4 przejmie ruch, a końce tunelu pozostaną logicznie takie same. Przykładowa dodatkowa adresacja (nie jest określona w PDF):

```text
R1 -- R2 -- R3   (pierwotne łącza 150.0.0.0/30 i 150.0.0.4/30)
 |           |
 +----R4-----+   (R1–R4: 150.0.1.0/30; R4–R3: 150.0.1.4/30)
Loopback R1: 10.255.1.1/32; Loopback R3: 10.255.3.3/32
```

Załóż R1=.1 i R4=.2 na pierwszym dodatkowym łączu, R4=.5 i R3=.6 na drugim. Skonfiguruj fizyczne porty. Na R2 i R4 dodaj trasy do obu loopbacków odpowiednio przez bezpośredniego sąsiada R1/R3 (R2: 150.0.0.1 i 150.0.0.6; R4: 150.0.1.1 i 150.0.1.6). Na końcach:

```text
! R1 — fragment
interface Loopback0
 ip address 10.255.1.1 255.255.255.255
exit
ip route 0.0.0.0 0.0.0.0 150.0.1.2 200
crypto isakmp key agh_rulez address 10.255.3.3
interface Tunnel0
 tunnel source Loopback0
 tunnel destination 10.255.3.3
exit
! R3 — fragment
interface Loopback0
 ip address 10.255.3.3 255.255.255.255
exit
ip route 0.0.0.0 0.0.0.0 150.0.1.5 200
crypto isakmp key agh_rulez address 10.255.1.1
interface Tunnel0
 tunnel source Loopback0
 tunnel destination 10.255.1.1
exit
```

Pierwotne defaulty AD 1 pozostają z bazy; można zamiast nich lub dodatkowo użyć bardziej precyzyjnych tras /32 do peer loopbacków, głównej i zapasowej. Nie rozgłaszaj peer loopbacków przez sam tunel. Pinguj z loopbacka przed włączeniem ochrony; wyłącz główną drogę i sprawdź next hop oraz ESP. Awaria odległego segmentu bez utraty lokalnego next hopa może wymagać dynamicznego routingu lub śledzenia IP SLA. Stabilne adresy końców nie gwarantują braku przerwy, ale umożliwiają przełączenie transportu bez zmiany konfiguracji peerów.

### 4.8. Porównanie trzech wariantów

| Cecha | GRE | Policy-based IPsec #1 | GRE/IPsec lub VTI #2 |
|---|---|---|---|
| Szyfrowanie | Nie | Tak | Tak |
| Interfejs Tunnel | Tak | Nie | Tak |
| Wybór ruchu | Routing | Crypto ACL na właściwym porcie | Routing do Tunnel0 |
| ACL lustrzana | Nie | Tak | Nie (w tym labie) |
| OSPF przez tunel | Tak | Nie jako typowe logiczne łącze | GRE: tak; VTI: zależy od wsparcia |
| Polecenie kluczowe | `tunnel destination` | `crypto map ...` | `tunnel protection ipsec profile ...` |

---

## 5. Lab 3 — VPDN, L2TP, IPsec, RADIUS, DNS

Źródło: `vpn_inf2526_lab03-VPDN.pdf`, s. 1–11. W odróżnieniu od poprzedniego labu, nie łączymy dwóch całych sieci z ustalonymi routerami. Klient Windows na zewnątrz dzwoni logicznie do serwera VPN, loguje się i dostaje adres z puli.

### 5.1. Pojęcia i przebieg połączenia

VPDN (Virtual Private Dial-up Network) to mechanizm zdalnego dostępu wykorzystujący tunelowanie sesji PPP. L2TP (Layer 2 Tunneling Protocol) kapsułkuje PPP; typowo UDP 1701. L2TP sam nie szyfruje, dlatego tutaj działa pod IPsec w trybie transport. PPP (Point-to-Point Protocol) negocjuje parametry łącza (LCP), uwierzytelnianie i parametry IP (IPCP).

- LAC (L2TP Access Concentrator) inicjuje/pośredniczy w tunelu; klient Windows może sam inicjować L2TP.
- LNS (L2TP Network Server) kończy tunel i sesję PPP, tu R2.
- CHAP (Challenge Handshake Authentication Protocol) wykorzystuje challenge i odpowiedź zależną od sekretu, zamiast wysyłać jawne hasło jak PAP. W tym ćwiczeniu klasyczny CHAP (nie MS-CHAPv2).
- `Virtual-Template` jest szablonem konfiguracji sesji, a `Virtual-Access` rzeczywistym dynamicznym interfejsem klienta. Nie ustawiamy ręcznie po jednym Virtual-Access dla każdego PC.
- `ip unnumbered Loopback0` pożycza lokalny adres IP interfejsu loopback. Klient nadal dostaje swój osobny IP z puli.

```text
Windows -> IKE (PSK) -> IPsec SA -> L2TP -> PPP/CHAP -> IP klienta + DNS -> ruch do LAN
```

Dwa niezależne sekrety: PSK IPsec (`AGH_rulez`) uwierzytelnia warstwę IKE; login i hasło (`AGH/to_my` albo `Kozio/Mato`) uwierzytelniają użytkownika PPP. Dodatkowo RADIUS używa trzeciego sekretu między R2 i serwerem AAA. Nie mieszaj ich.

### 5.2. Topologia i podstawy routingu

`gr` to numer grupy, np. 10,20,...,60. Slajdy czasami pokazują nieistniejącą grupę 0. W poniższej konfiguracji konsekwentnie używam **gr = 10**. Jeśli masz inną grupę, zmień trzeci oktet wszędzie, także w kliencie i FreeRADIUS. Nie zmieniaj adresów w stylu `10.1.gr.2` bez podstawienia liczby.

```text
R1 ---------------- R2 ---------------- R3 ---------------- PC1/PC2
10.1.10.1        .2 LAN    .2 WAN     .3 WAN  .44 LAN       .1 / .2
   10.1.10.0/24           150.0.10.0/24       180.0.10.0/24
                     Lo0: 10.3.10.2/32
                     PULA: 10.4.10.1–10.4.10.15
```

PC1: 180.0.10.1/24; PC2: 180.0.10.2/24; obie bramy 180.0.10.44. R1 traktowany jak końcówka w LAN (bez potrzeby dynamicznego routingu), R2 serwer VPN, R3 router publiczny. R1 może być także serwerem DNS. Nazwy fizycznych portów przyjęte przykładowo.

**R1:**

```text
conf t
interface fa0/0
 ip address 10.1.10.1 255.255.255.0
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 10.1.10.2
end
```

**R2:**

```text
conf t
interface fa0/0
 description inside
 ip address 10.1.10.2 255.255.255.0
 no shutdown
exit
interface s0/0
 description outside
 ip address 150.0.10.2 255.255.255.0
 no shutdown
exit
interface Loopback0
 ip address 10.3.10.2 255.255.255.255
exit
ip route 180.0.10.0 255.255.255.0 150.0.10.3
access-list 101 deny ip any 10.1.10.0 0.0.0.255
access-list 101 permit ip any any
interface s0/0
 ip access-group 101 in
exit
end
```

**R3:**

```text
conf t
interface s0/0
 ip address 150.0.10.3 255.255.255.0
 no shutdown
exit
interface fa0/0
 ip address 180.0.10.44 255.255.255.0
 no shutdown
exit
ip route 0.0.0.0 0.0.0.0 150.0.10.2
end
```

ACL 101 jest przykładową realizacją wymagania ze slajdu 4 (PDF nie podaje jej numeru ani kompletnej składni): blokuje bezpośredni ruch do wewnętrznego LAN na porcie outside, a pozostały ruch przepuszcza. Nie oznacza pełnego firewalla; w szczególności zezwolenia dla VPN i blokowanie innych usług wymagają świadomej polityki. Pakiety L2TP/IPsec z zewnątrz mają docelowy IP 150.0.10.2, więc nie są odrzucane tą pierwszą regułą. Odszyfrowany ruch PPP wchodzi przez interfejs Virtual-Access. W ostrzejszej ACL uwzględnij IKE UDP 500, NAT-T UDP 4500 i ESP; nie wystawiaj niechronionego L2TP bez potrzeby.

Przed VPN na PC:

```powershell
ping -t 10.1.10.2
ping -t 150.0.10.2
```

Pierwszy nie powinien działać (ACL), drugi powinien (publiczny serwer VPN). Oba uruchom w osobnych oknach. Jeżeli oba nie działają, nie przechodź do kryptografii, tylko popraw adresy, bramę i routing.

### 5.3. Konfiguracja użytkowników, puli i Virtual-Template

**R2, zgodnie ze slajdami 5–6:**

```text
conf t
username AGH password to_my
username Kozio password Mato
ip local pool PULA 10.4.10.1 10.4.10.15
async-bootp dns-server 10.1.10.1
interface Virtual-Template 4
 ip unnumbered Loopback0
 ppp authentication chap
 peer default ip address pool PULA
exit
```

`username ... password ...` tworzy lokalne dane logowania. W klasycznym CHAP serwer potrzebuje odzyskiwalnego sekretu do obliczenia odpowiedzi; nie podmieniaj mechanicznie na hash `secret`, który może nie współpracować z CHAP. `ip local pool` przydziela adresy sesji, to nie DHCP dla fizycznego Ethernetu. IPCP negocjuje parametry IP. `async-bootp dns-server` wskazuje wewnętrzny DNS przekazywany klientowi na wspieranym IOS. Pula 15 adresów daje maksymalnie 15 jednoczesnych przydziałów, jeśli nie ma innych ograniczeń.

### 5.4. VPDN i warstwa ochrony IPsec

**R2 — ciąg dalszy:**

```text
vpdn enable
vpdn-group INF4
 accept-dialin
  protocol l2tp
  virtual-template 4
 exit
exit
crypto isakmp policy 100
 authentication pre-share
 encryption 3des
 hash sha
 group 2
exit
crypto isakmp key AGH_rulez address 0.0.0.0 0.0.0.0
crypto ipsec transform-set FOR_WIN10 esp-3des esp-sha-hmac
 mode transport
exit
crypto map MAPA 10 ipsec-isakmp profile PROF
 set transform-set FOR_WIN10
exit
vpdn-group INF4
 no l2tp tunnel authentication
 l2tp security crypto-profile PROF
exit
interface s0/0
 crypto map MAPA
exit
end
```

To historyczna składnia dokładnie tego typu profilu ze slajdów 7, 9, 12 i 14 (wersja dla routerów 1–3 w zestawach). Nie zastępuj jej na ślepo `crypto ipsec profile PROF` z labu site-to-site: to inne użycie. W razie niedostępności komendy sprawdź model/IOS i instrukcję prowadzącego, nie zakładaj, że dowolny symulator obsługuje VPDN.

- `accept-dialin` — oczekiwanie na klientów przychodzących; `protocol l2tp` i `virtual-template 4` powiązanie z PPP.
- IKE: 3DES/SHA/DH2, PSK dla dowolnego adresu zewnętrznego klienta (nie znamy go z góry).
- ESP: 3DES + HMAC SHA-1, transport mode.
- `crypto map ... profile PROF` — profil dla dynamicznych połączeń VPDN.
- `no l2tp tunnel authentication` wyłącza dodatkowe uwierzytelnianie tunelu L2TP, ale nie wyłącza IKE PSK ani PPP CHAP. To celowa konfiguracja w labie dla zgodności z klientem.
- `l2tp security crypto-profile PROF` wiąże L2TP z ochroną; `crypto map MAPA` aktywuje na zewnętrznym porcie.

### 5.5. Windows 10 — konfiguracja klienta

Na s. 6, slajd 16, zrzut pokazuje wbudowany klient Windows i ręczne wskazanie CHAP.

1. Ustawienia → Sieć i Internet → VPN → Dodaj połączenie VPN.
2. Dostawca: Windows (wbudowany). Nazwa dowolna, np. AGH-LAB.
3. Adres serwera: `150.0.10.2` (WAN R2, nie jego loopback ani LAN).
4. Typ VPN: **L2TP/IPsec z kluczem wstępnym (pre-shared key)**, klucz `AGH_rulez` (wielkość liter ma znaczenie).
5. Typ logowania: nazwa użytkownika i hasło, np. `Kozio` / `Mato` albo `AGH` / `to_my`.
6. W klasycznych połączeniach sieciowych (`ncpa.cpl`), właściwości połączenia VPN → Security: L2TP/IPsec, wymagaj szyfrowania zgodnie ze slajdem, wybierz Allow these protocols i zaznacz **CHAP**, zamiast PAP/MS-CHAPv2/EAP.
7. Połącz. Jeżeli klient zgłasza problem z legacy kryptografią lub wymaganą metodą PPP, sprawdź wersję Windows i obraz IOS; nie wyłączaj zabezpieczeń systemu globalnie w ciemno.

Po połączeniu `ipconfig /all` powinien pokazać adapter PPP z przydziałem 10.4.10.x; `route print` ma wskazywać drogę do 10.1.10.0/24 przez VPN (przez default VPN albo split tunneling). Jeśli potrzebna tylko konkretna sieć, można na Windows użyć `Add-VpnConnectionRoute -ConnectionName 'AGH-LAB' -DestinationPrefix '10.1.10.0/24'` w PowerShell i odpowiedniego ustawienia split tunneling. To uzupełnienie, nie wymóg ze slajdu. Nie myl adresu fizycznego 180.0.10.x z adresem VPN 10.4.10.x.

Testy: `ping 10.1.10.2`, `ping 10.1.10.1`. Przed VPN blokada, po VPN oczekiwana osiągalność przez logiczny interfejs. Pamiętaj o drodze powrotnej: R1 ma default do R2, a R2 tworzy trasę do aktywnego adresu klienta poprzez Virtual-Access (sprawdź `show ip route`).

### 5.6. Diagnostyka VPDN

```text
show ip interface brief
show vpdn session
show vpdn tunnel
show ip local pool PULA
show crypto isakmp sa
show crypto ipsec sa
show ip route
```

Na s. 7–8 instrukcji przykładowo widać `Virtual-Access2.1` up/up z IP 10.3.0.2 (dla grupy 0) pożyczonym z Loopback0. `Virtual-Template4` może być down/down i jest to normalne: to szablon. `show vpdn session` pokazuje `est` (established), nazwę użytkownika i interfejs. `show ip local pool PULA` po jednym kliencie pokazuje 14 free, 1 in use i mapowanie adresu na sesję. Po drugim kliencie oczekuj dwóch przydziałów.

Gdy nie działa:

| Etap | Co sprawdzić |
|---|---|
| Brak publicznego pingu | Adresy, bramy, trasy, ACL outside |
| Brak IKE SA | PSK, 3DES/SHA/DH2, UDP 500/4500 |
| IKE działa, brak L2TP | ESP, transport mode, `MAPA`, `PROF`, `vpdn enable` |
| L2TP jest, logowanie nie działa | Login, hasło, CHAP, AAA, RADIUS |
| Sesja jest, brak IP | `peer default ip address pool PULA`, zajętość puli |
| IP jest, brak LAN | Trasy klienta, R1 default, Virtual-Access, ACL |
| IP działa, nazwy nie | DNS, UDP/TCP 53, konfiguracja klienta |

Dodatkowo na obsługiwanym IOS: `debug vpdn l2x-events`, `debug ppp authentication`, `debug radius`, `undebug all`. Sprawdź `debug vpdn ?` jeśli nazwy się różnią.

### 5.7. AAA i RADIUS

Źródło: s. 9–10, slajdy 28–31. Rozszerzenie z lokalnej bazy do centralnego uwierzytelnienia.

AAA = Authentication (kim jesteś?), Authorization (co wolno?), Accounting (co/kiedy robiłeś?). RADIUS to protokół klient–serwer: router R2 pełni rolę NAS/klienta RADIUS, serwer w LAN sprawdza użytkowników. Port UDP 1812 authentication, UDP 1813 accounting. PSK `AGHRAD` jest sekretem klienta RADIUS (nie hasłem użytkownika VPN). RADIUS klasyczny nie szyfruje całej komunikacji, więc używaj w zaufanej sieci.

W rozszerzonej topologii jeden PC przenosimy do sieci wewnętrznej jako serwer RADIUS `10.1.10.44/24`, brama `10.1.10.2`. Jeżeli chcesz podłączyć potem dwóch klientów zewnętrznych jednocześnie, potrzebujesz dodatkowego hosta/VM albo rozdzielonej infrastruktury. W instrukcji na slajdzie 33 pokazano drugi klient; nie zakładam, że wszystkie role można pełnić na tych samych dwóch portach jednocześnie bez dodatkowej konfiguracji.

**R2 — po działającym lokalnym VPDN:**

```text
conf t
aaa new-model
radius-server host 10.1.10.44 auth-port 1812 acct-port 1813 key AGHRAD
aaa authentication ppp PPP_AUTH group radius local
aaa accounting network PPP_ACCT start-stop group radius
interface Virtual-Template 4
 ppp authentication chap PPP_AUTH
 ppp accounting PPP_ACCT
exit
end
```

`aaa new-model` aktywuje AAA i może wpływać także na logowanie administracyjne — zachowaj dostęp przez konsolę i sprawdź lokalne konto administracyjne, zanim zmienisz metody. `PPP_AUTH` to nazwa listy metod. `group radius local`: najpierw RADIUS, lokalna baza awaryjnie gdy metoda RADIUS nie odpowiada/zwraca błąd, a nie po normalnym Access-Reject. `start-stop` wysyła komunikat accounting na start i zakończenie sesji sieciowej. `ppp authentication chap PPP_AUTH` wiąże listę z szablonem. Zrestartuj połączenie klienta, żeby nowa sesja dostała nową konfigurację.

Jeżeli router wysyła RADIUS z innego IP niż 10.1.10.2, skonfiguruj na wspieranym IOS `ip radius source-interface fa0/0` albo dodaj faktyczny adres klienta w FreeRADIUS. Nowsza składnia `radius server NAZWA` różni się od `radius-server host` z labu.

**FreeRADIUS.NET — instrukcja dla starego pakietu Windows:**

W `C:\FreeRADIUS.NET\etc\raddb\clients.conf`:

```text
client 10.1.10.2/32 {
    secret = AGHRAD
    shortname = BRZEG
}
```

W `users.conf`, na slajdzie:

```text
fiki User-Password=="miki"
```

W nowszym FreeRADIUS odpowiednikiem jest często wpis w `mods-config/files/authorize`:

```text
fiki Cleartext-Password := "miki"
```

Klasyczny CHAP wymaga, żeby RADIUS miał dostęp do właściwego sekretu użytkownika; dokładna składnia zależy od wersji. Uruchom serwer w katalogu FreeRADIUS.NET: `start_radiusd_debug.bat`. Na Linuxie nowsze wersje zwykle `freeradius -X` lub `radiusd -X`. Sprawdź Windows firewall na UDP 1812/1813. Połącz klienta VPN jako `fiki` z hasłem `miki`; PSK IPsec pozostaje `AGH_rulez`.

Oczekuj Access-Request → Access-Accept oraz Accounting-Request Start/Stop. Przy Access-Reject sprawdź poświadczenia, metodę CHAP i format wpisu. Przy braku odpowiedzi sprawdź ping R2→serwer, firewall, secret klienta i źródłowy IP. `show radius statistics`, `show aaa sessions` jeśli dostępne. `test aaa group radius ...` może testować inne metody niż rzeczywiste PPP/CHAP, dlatego ostateczny test to faktyczne połączenie VPN.

### 5.8. DNS na R1

Źródło: slajd 32. R1 może oferować lokalną usługę DNS.

```text
conf t
ip dns server
ip domain name pacanow.net
ip dns primary pacanow.net soa dns.pacanow.net maciejkoza@pacanow.net
ip host dns.pacanow.net 10.1.10.1
ip host radius.pacanow.net 10.1.10.44
ip host mato1ek.pacanow.net 10.4.10.1
ip host mato2ek.pacanow.net 10.4.10.2
end
```

`ip dns server` — odpowiadanie na zapytania DNS. `ip domain name` ustawia domenę routera. `ip dns primary ... soa ...` — konfiguracja lokalnej strefy autorytatywnej, nazwa serwera i kontakt administratora. `ip host` tworzy statyczne rekordy nazw. Rekordy dla adresów z dynamicznej puli nie śledzą automatycznie przydziału użytkownika — pokazują prosty przykład labu.

Na Windows po VPN:

```powershell
ipconfig /all
nslookup dns.pacanow.net 10.1.10.1
nslookup radius.pacanow.net 10.1.10.1
ping radius.pacanow.net
```

DNS może rozwiązywać nazwę mimo niedostępności danego hosta; ping może też być blokowany firewallem. Rozdziel test rozwiązywania nazw od testu łączności.

---

## 6. OSPF — routing wewnątrz AS

Uzupełnienie teorii do obu instrukcji BGP, w których OSPF jest wymagany, lecz nie ma pełnej konfiguracji. Przyda się też przy GRE/IPsec.

### 6.1. Idea działania

OSPF (Open Shortest Path First) to IGP (Interior Gateway Protocol), protokół typu link-state. Routery wymieniają informacje o stanie łączy (LSA), tworzą bazę LSDB i liczą najkrótsze ścieżki algorytmem Dijkstry (SPF). Metryką jest sumaryczny koszt łączy, nie liczba hopów. OSPF działa bezpośrednio nad IP jako protokół 89, używa m.in. multicastu 224.0.0.5 i 224.0.0.6.

AS (Autonomous System) to domena routingu pod wspólną polityką administracyjną. OSPF działa wewnątrz niej; area jest podziałem OSPF, nie AS. Area 0 jest obszarem szkieletowym w architekturze wieloobszarowej. Lab BGP1 używa pojedynczego area 100; pojedynczy obszar może działać również bez area 0. Lab BGP2 nie narzuca numeru area — w przykładach używam 0.

### 6.2. Konfiguracja i znaczenie liczb

```text
conf t
router ospf 1
 router-id 1.1.1.1
 network 172.20.100.0 0.0.0.255 area 0
 network 10.0.0.1 0.0.0.0 area 0
exit
end
```

- `1` w `router ospf 1` — lokalny process ID. Nie musi być taki sam na sąsiadach. To nie numer AS, nie koszt i nie area.
- `area 0` — identyfikator obszaru, na wspólnym łączu musi być taki sam.
- `router-id` — unikatowy identyfikator 32-bitowy w formacie IPv4, nie musi być adresem osiągalnego interfejsu. Gdy nie ustawiony ręcznie, IOS wybiera zwykle najwyższy adres loopback, a w jego braku najwyższy aktywny fizyczny IP podczas wyboru RID.
- `network ... wildcard area ...` **wybiera lokalne interfejsy po ich adresach IP**, aktywuje na nich OSPF i ogłasza ich sieci. Nie dodaje sztucznej trasy do dowolnego wpisanego prefiksu.
- `network 10.0.0.1 0.0.0.0 area 0` pasuje dokładnie do interfejsu o IP 10.0.0.1. Jeśli to Loopback0, zostanie ogłoszony jako /32 (domyślne zachowanie dla loopbacków).

Alternatywna składnia na obsługiwanym IOS:

```text
interface fa0/0
 ip ospf 1 area 0
```

### 6.3. Praktyczne polecenia

```text
router ospf 1
 passive-interface default
 no passive-interface s0/1
exit
interface s0/1
 ip ospf cost 10
exit
```

`passive-interface` blokuje tworzenie sąsiedztwa i wysyłanie Hello na danym porcie, ale sieć nadal może być rozgłaszana w OSPF. Stosuj na LAN do PC i loopbackach, nie na łączach do routerów OSPF. `ip ospf cost` pozwala jawnie ustawić koszt; niższy jest lepszy. Na nowym IOS można zmieniać `auto-cost reference-bandwidth`, ale spójnie na wszystkich routerach.

Aby rozgłosić istniejącą trasę domyślną do routerów wewnętrznych:

```text
router ospf 1
 default-information originate
```

Bez `always` typowo wymaga domyślnej trasy w RIB. `always` może ogłaszać default mimo braku realnego wyjścia — ryzyko blackhole. Polecenie nie oznacza automatycznego importu całej tablicy BGP. Można też użyć `redistribute`, ale wymaga ostrożnej polityki, żeby uniknąć pętli/wycieków tras.

### 6.4. Diagnostyka OSPF

```text
show ip ospf neighbor
show ip ospf interface brief
show ip ospf interface s0/1
show ip ospf database
show ip protocols
show ip route ospf
```

Sąsiedztwo: Down → Init → 2-Way → ExStart → Exchange → Loading → Full. Na sieci broadcast dwaj DROther mogą poprawnie pozostać w 2-Way; z DR/BDR oczekuj Full. Na point-to-point zwykle Full. DR/BDR redukują liczbę pełnych sąsiedztw w sieci wielodostępowej.

Brak sąsiada: port, podsieć, area, Hello/Dead, typ sieci, auth, passive-interface, ACL blokująca IP 89. Stanie w ExStart/Exchange może wskazywać m.in. różnicę MTU. Duplikat router-id również jest błędem. Jeśli zmieniasz router-id w działającym procesie, może być potrzebny `clear ip ospf process` (przerywa sąsiedztwa).

---

## 7. BGP 1 — podstawy i non-transit AS

Źródło: `vpn_inf1314_lab3-cw2-BGP1 (1).pdf`, s. 1–2. Dwa ISP i sieć firmy HQ–BR. Najpierw BGP, następnie filtr uniemożliwiający tranzyt przez firmę.

### 7.1. BGP od podstaw

BGP (Border Gateway Protocol) jest protokołem path-vector. Nie szuka po prostu najkrótszej drogi w całym Internecie — pozwala realizować polityki ogłaszania i wyboru tras. Działa nad TCP 179. Sąsiedzi są zwykle konfigurowani ręcznie. Po zestawieniu TCP i wymianie OPEN/KEEPALIVE BGP przekazuje UPDATE (prefiksy, atrybuty, wycofania). NOTIFICATION sygnalizuje błędy i zamknięcie sesji.

- eBGP — sesja między różnymi AS. Zwykle bezpośredni sąsiad, domyślny TTL 1 na klasycznym IOS.
- iBGP — sesja wewnątrz jednego AS. Może przebiegać przez inne routery, potrzebuje osiągalności IP (np. OSPF). Nie zastępuje IGP.
- ASN — identyfikator AS (np. 100, 200, 300 w labie), nie jest numerem procesu OSPF.
- NLRI — informacja o osiągalnym prefiksie.
- AS_PATH — lista AS na ścieżce; lokalny ASN w otrzymanej ścieżce zwykle oznacza pętlę i powoduje odrzucenie.
- NEXT_HOP — IP, przez który należy osiągnąć prefiks; musi być rozwiązywalny w RIB.
- BGP ma własną tablicę tras kandydackich, a najlepsze mogą trafić do globalnej tablicy routingu. Najlepsza trasa BGP nie musi wygrać z trasą innego protokołu do tego samego prefiksu (AD).

`router bgp 100` ustawia lokalny AS. `neighbor X remote-as Y` deklaruje sąsiada o IP X i ASN Y. Jeżeli Y=100, jest to iBGP; jeśli Y≠100, eBGP.

```text
router bgp 100
 neighbor 10.0.0.1 remote-as 200
 network 192.168.1.0 mask 255.255.255.0
```

**Najczęstsza pułapka:** `network` w BGP nie włącza protokołu na interfejsie. Wprowadza do BGP prefiks, jeśli istnieje dokładnie taka trasa w RIB (ta sama sieć i maska). Jeżeli masz dwa /25, nie możesz automatycznie ogłosić ich /24 jedną komendą `network /24` bez trasy /24 lub innego mechanizmu agregacji.

### 7.2. Topologia BGP1

```text
H2 -- 12.0.1.0/24 -- ISP1 (AS 200)      ISP2 (AS 300) -- Lo1 172.16.1.0/24
                       .1                    .1
               10.0.0.0/30             172.16.0.0/30
                       .2                    .2
                             HQ (AS 100)
                                |
                          192.168.0.0/24 (OSPF area 100)
                                |
                               BR
                                |
                          192.168.1.0/24 -- H1
```

Uzupełniona adresacja i porty do przykładu:

| Router | Port / sieć | IP |
|---|---|---|
| HQ | s0/0 do ISP1 | 10.0.0.2/30 |
| HQ | s0/1 do ISP2 | 172.16.0.2/30 |
| HQ | fa0/0 do BR | 192.168.0.1/24 |
| BR | fa0/0 do HQ | 192.168.0.2/24 |
| BR | fa0/1 LAN | 192.168.1.1/24 |
| ISP1 | s0/0 do HQ | 10.0.0.1/30 |
| ISP1 | fa0/0 LAN | 12.0.1.1/24 |
| ISP2 | s0/0 do HQ | 172.16.0.1/30 |
| ISP2 | Loopback1 | 172.16.1.1/24 |
| H1 | LAN | 192.168.1.2/24, GW 192.168.1.1 |
| H2 | LAN | 12.0.1.2/24, GW 12.0.1.1 |

Slajd topologii pokazuje Lo1, choć tekst testu nazywa ją lo0. Tutaj stosuję Lo1; nazwa nie ma znaczenia dla osiągalności IP. Ustaw wszystkie fizyczne interfejsy według tabeli (`ip address`, `no shutdown`); pełny przykład formy poleceń jest w poprzednich rozdziałach. Na ISP2 utwórz `interface Loopback1` i ustaw adres /24.

### 7.3. HQ i BR — OSPF

HQ:

```text
conf t
router ospf 1
 router-id 1.1.1.1
 network 192.168.0.0 0.0.0.255 area 100
exit
end
```

BR:

```text
conf t
router ospf 1
 router-id 2.2.2.2
 network 192.168.0.0 0.0.0.255 area 100
 network 192.168.1.0 0.0.0.255 area 100
 passive-interface fa0/1
exit
ip route 0.0.0.0 0.0.0.0 192.168.0.1
end
```

Trasa domyślna na BR jest uzupełnieniem: BR nie działa jako BGP speaker, a musi wiedzieć, gdzie wysyłać ruch do ISP. HQ uzyskuje trasę do 192.168.1.0/24 przez OSPF. Sprawdź, zanim wpiszesz `network` BGP.

### 7.4. eBGP na wszystkich routerach

HQ (komendy ze slajdu 2):

```text
conf t
router bgp 100
 neighbor 10.0.0.1 remote-as 200
 neighbor 172.16.0.1 remote-as 300
 network 192.168.0.0 mask 255.255.255.0
 network 192.168.1.0 mask 255.255.255.0
exit
end
```

ISP1 (analogicznie):

```text
conf t
router bgp 200
 neighbor 10.0.0.2 remote-as 100
 network 12.0.1.0 mask 255.255.255.0
exit
end
```

ISP2:

```text
conf t
router bgp 300
 neighbor 172.16.0.2 remote-as 100
 network 172.16.1.0 mask 255.255.255.0
exit
end
```

Na nowszym IOS IPv4 unicast może być aktywne domyślnie; jeśli obraz wymaga rodziny adresowej, wejdź w `address-family ipv4 unicast`, aktywuj sąsiada (`neighbor X activate`) i umieść `network` oraz polityki tam. Nie mieszaj bez potrzeby składni z dwóch trybów.

```text
show ip bgp summary
show ip bgp
show ip route bgp
show ip bgp neighbors
show ip bgp neighbors 10.0.0.1 advertised-routes
```

Po zestawieniu sesji HQ ma drogi do sieci obu ISP. ISP1 może otrzymać od HQ prefiks ISP2 z AS_PATH `100 300`; ISP2 otrzyma prefiks ISP1 z `100 200`. HQ stał się routerem tranzytowym. H1 może pingować H2 i Lo1; ISP1 może osiągać Lo1 (test ze źródła 12.0.1.1, dla którego istnieje trasa zwrotna). Przykład slajdu wprost oczekuje ograniczenia tego tranzytu.

### 7.5. Non-transit AS — nie przewoź cudzego ruchu

Firma chce używać obu ISP dla własnych klientów, ale nie udostępniać swojego łącza jako drogi od jednego operatora do drugiego. Rozwiązanie: ogłaszamy do obu **wyłącznie własne sieci**. Nie blokujemy przyjmowania ich tras.

HQ — dokładnie ze slajdu 3:

```text
conf t
access-list 1 permit 192.168.0.0 0.0.1.255
router bgp 100
 neighbor 10.0.0.1 distribute-list 1 out
 neighbor 172.16.0.1 distribute-list 1 out
exit
end
```

`out` dotyczy ogłoszeń wychodzących od HQ do każdego operatora. ACL 1 obejmuje 192.168.0.x i 192.168.1.x. Zatrzymuje cudze prefiksy, a nie fizyczne pakiety IP. Instrukcja używa `clear ip bgp *` do odświeżenia; jest to twardy reset wszystkich sesji BGP na routerze. Jeżeli IOS wspiera, łagodniejszy wariant:

```text
clear ip bgp 10.0.0.1 soft out
clear ip bgp 172.16.0.1 soft out
```

Spodziewany skutek: ISP1 nie zna trasy do ISP2, ISP2 nie zna trasy do ISP1, ale oba znają sieci AS100. HQ nadal zna oba ISP. Testuj tablice BGP na obu operatorach, nie tylko HQ. Jeżeli dodasz ręczne defaulty/alternatywne trasy na ISP, ping może dać inny wynik; filtr BGP nie jest pełnym filtrem tranzytu pakietów.

**Dokładniejsza alternatywa:** ACL standardowa przy filtracji BGP dopasowuje adres prefiksu, ale nie sprawdza precyzyjnie jego długości. Prefix-list pozwala wymusić dokładnie dwa /24:

```text
ip prefix-list ONLY_OURS seq 10 permit 192.168.0.0/24
ip prefix-list ONLY_OURS seq 20 permit 192.168.1.0/24
router bgp 100
 no neighbor 10.0.0.1 distribute-list 1 out
 no neighbor 172.16.0.1 distribute-list 1 out
 neighbor 10.0.0.1 prefix-list ONLY_OURS out
 neighbor 172.16.0.1 prefix-list ONLY_OURS out
```

Nie konfiguruj obu alternatyw równocześnie dla tego samego celu. Prefix-list bez `ge/le` wymaga dokładnej długości prefiksu; `192.168.0.0/23 ge 24 le 24` dopuszcza dokładnie jego dwa /24. W zadaniu z ACL użyj składni wymaganej przez prowadzącego.

---

## 8. BGP 2 — BGP z PAT oraz redundancja

Źródło: `vpn_inf1314_lab4-BGP2 (2).pdf`, s. 1–2. Dwa niezależne scenariusze: A — PAT + ogłaszanie puli globalnej; B — dwa łącza, iBGP, MED i LOCAL_PREF. Nie łącz ich automatycznie, chyba że zadanie tego wymaga.

### 8.1. Scenariusz A — adresacja i idea BGP + PAT

```text
PC/TFTP -------- R2 -------- R1 -------- ISP (AS 200)
                  OSPF AS 100   eBGP           Lo0 ... Lo3
                     NAT na R1  150.0.0.1/30 -- 150.0.0.2/30
```

Dane z PDF:

- Adresacja AS100: 172.20.100.0/24.
- Łącze R1–ISP: 150.0.0.0/30.
- Pula PAT: 200.0.0.224/29.
- Loopbacki ISP: 155.0.nr_intf.0/24 (np. 155.0.0.1–155.0.3.1 w odpowiednich /24).
- Najpierw ogłaszamy 172.20.100.0/24 i testujemy, następnie ogłaszamy pulę PAT, włączamy translację i wycofujemy prywatny prefiks.

Adresacja wewnętrzna nie jest rozpisana na porty, więc przykładowo dzielę /24 na LAN /25 i link /30:

| Urządzenie | Interfejs | IP |
|---|---|---|
| PC/TFTP | LAN | 172.20.100.10/25, GW 172.20.100.1 |
| R2 | fa0/0 do PC | 172.20.100.1/25 |
| R2 | s0/0 do R1 | 172.20.100.130/30 |
| R1 | s0/1 do R2 | 172.20.100.129/30 |
| R1 | s0/0 do ISP | 150.0.0.1/30 |
| ISP | s0/0 do R1 | 150.0.0.2/30 |

**R2:**

```text
conf t
interface fa0/0
 ip address 172.20.100.1 255.255.255.128
 no shutdown
exit
interface s0/0
 ip address 172.20.100.130 255.255.255.252
 no shutdown
exit
router ospf 1
 router-id 2.2.2.2
 network 172.20.100.0 0.0.0.255 area 0
 passive-interface fa0/0
exit
ip route 0.0.0.0 0.0.0.0 172.20.100.129
end
```

**R1 — baza:**

```text
conf t
interface s0/1
 ip address 172.20.100.129 255.255.255.252
 no shutdown
exit
interface s0/0
 ip address 150.0.0.1 255.255.255.252
 no shutdown
exit
router ospf 1
 router-id 1.1.1.1
 network 172.20.100.0 0.0.0.255 area 0
exit
ip route 172.20.100.0 255.255.255.0 Null0 250
router bgp 100
 neighbor 150.0.0.2 remote-as 200
 network 172.20.100.0 mask 255.255.255.0
exit
end
```

`Null0` to interfejs odrzucający. Trasa agregująca /24 jest tutaj świadomym uzupełnieniem, aby `network /24` działał. R1 ma prawdziwą trasę OSPF /25 do LAN, która jest bardziej szczegółowa i wygrywa. Nieużywane adresy z /24 są odrzucane. W praktyce agreguj tylko własne zakresy i uważaj na awarie: bez tras składowych statyczny agregat nadal może być ogłaszany, tworząc blackhole. Jeżeli nie wolno użyć agregatu Null0, ogłaszaj konkretne istniejące prefiksy lub użyj odpowiednio warunkowej agregacji.

**ISP:**

```text
conf t
interface s0/0
 ip address 150.0.0.2 255.255.255.252
 no shutdown
exit
interface Loopback0
 ip address 155.0.0.1 255.255.255.0
exit
interface Loopback1
 ip address 155.0.1.1 255.255.255.0
exit
interface Loopback2
 ip address 155.0.2.1 255.255.255.0
exit
interface Loopback3
 ip address 155.0.3.1 255.255.255.0
exit
router bgp 200
 neighbor 150.0.0.1 remote-as 100
 network 155.0.0.0 mask 255.255.255.0
 network 155.0.1.0 mask 255.255.255.0
 network 155.0.2.0 mask 255.255.255.0
 network 155.0.3.0 mask 255.255.255.0
exit
end
```

Test: z PC/TFTP ping 155.0.0.1, ... 155.0.3.1. R2 kieruje do R1, R1 zna prefiksy przez eBGP, ISP zna agregat prywatny przez eBGP i może odpowiedzieć. To celowy etap testowy, nie docelowa polityka publicznego Internetu.

### 8.2. Ogłaszanie puli PAT i translacja na R1

Pula 200.0.0.224/29 nie jest podsiecią interfejsu WAN, więc samo utworzenie puli NAT nie gwarantuje istnienia trasy BGP. Dodaj dokładną trasę agregującą i ogłoś ją. W classic IOS, w tym zastosowaniu, przy ruchu powrotnym NAT outside→inside wykonuje translację docelową przed końcową decyzją routingu do LAN; dlatego Null0 dla agregatu nie odrzuca poprawnie dopasowanego ruchu powrotnego. Nieprzypisane/niepasujące adresy puli mogą zostać odrzucone.

R1:

```text
conf t
ip route 200.0.0.224 255.255.255.248 Null0
router bgp 100
 network 200.0.0.224 mask 255.255.255.248
exit
interface s0/1
 ip nat inside
exit
interface s0/0
 ip nat outside
exit
access-list 10 permit 172.20.100.0 0.0.0.255
ip nat pool PUBLIC 200.0.0.225 200.0.0.230 netmask 255.255.255.248
ip nat inside source list 10 pool PUBLIC overload
end
```

Pula wykorzystuje sześć hostów, nie adres sieci .224 ani broadcast .231. `pool PUBLIC overload` pozwala dzielić adresy puli za pomocą PAT. IOS nie musi rozdzielać ruchu równo między wszystkie adresy. Jeżeli prowadzący wymaga zwykłego dynamicznego NAT, usuń `overload` (konfiguracja i zachowanie różnią się).

Na starych IOS może być wymagane `no synchronization` w `router bgp 100`, zgodnie ze slajdem. Nie zastępuje ono dokładnej trasy w RIB wymaganej przez `network`. Synchronization to historyczna reguła wymagająca potwierdzenia pewnych tras iBGP przez IGP, aby uniknąć blackhole w sieci bez BGP na wszystkich routerach tranzytowych. W nowszych wersjach jest wyłączona domyślnie lub niedostępna.

**Wycofanie prywatnego prefiksu dopiero po sprawdzeniu puli:**

```text
conf t
router bgp 100
 no network 172.20.100.0 mask 255.255.255.0
exit
end
```

Nie usuwaj rzeczywistych tras do sieci wewnętrznych, tylko ogłoszenie. Opcjonalnie usuń statyczny agregat prywatny `no ip route 172.20.100.0 255.255.255.0 Null0 250`, jeżeli służył wyłącznie temu ogłoszeniu. Na ISP oczekuj BGP 200.0.0.224/29 przez 150.0.0.1 i braku ogłoszenia 172.20.100.0/24. Ping z PC do loopbacków nadal działa — ISP widzi źródło z puli globalnej i odsyła tam odpowiedzi. ISP nie potrzebuje trasy do prywatnego adresu PC.

```text
! R1
show ip nat translations
show ip nat statistics
show ip bgp
show ip bgp neighbors 150.0.0.2 advertised-routes
! ISP
show ip bgp
show ip route 200.0.0.225
```

Gdy PAT działa tylko na pierwszy pakiet lub widzisz wyłącznie translację bez odpowiedzi, sprawdź drogę powrotną do globalnego adresu. BGP i NAT to osobne mechanizmy: translacja nie ogłasza prefiksu, a ogłoszenie nie tłumaczy pakietów.

### 8.3. TFTP — kopia konfiguracji

Zgodnie z PDF kopie konfiguracji umieszczamy na serwerze TFTP w LAN. TFTP korzysta z UDP 69 dla początkowego żądania, transfer używa dalszych portów UDP. Nie szyfruje ani nie uwierzytelnia transferu; tylko w izolowanej sieci labowej.

Na PC uruchom serwer TFTP, wskaż katalog zapisu i zezwól na zapis oraz ruch w firewallu. Na R1/R2:

```text
ping 172.20.100.10
copy running-config tftp:
```

IOS zapyta o host (172.20.100.10) i nazwę pliku, np. `R1-running.cfg`. Opcjonalna składnia `copy running-config tftp://172.20.100.10/R1-running.cfg` zależy od wersji. Dla ISP po wycofaniu prywatnego prefiksu zwykły dostęp do TFTP w LAN nie musi działać — zrób kopię przed wycofaniem albo użyj uzgodnionej osobnej drogi administracyjnej. Nie otwieraj dostępu tylko po to, by umożliwić kopię, bez wymogu zadania. `copy tftp: running-config` może scalać konfigurację, a nie ją całkowicie zastępować; nie używaj w ciemno.

### 8.4. Scenariusz B — dwa łącza z ISP, iBGP, MED, LOCAL_PREF

```text
                    R1 --- 150.0.0.0/30 --- ISP (AS 200)
                    |    .1             .2   | Lo0–Lo3
PC1/PC2 --- R3      | iBGP (sesja logiczna)  |
                    |                        |
                    R2 --- 150.0.1.0/30 -----+
                         .1             .2
           AS 100: OSPF, 172.20.100.0/22
```

Cel: połączenie przez R1 jest podstawowe **w obu kierunkach**; przez R2 zapasowe. To dwa oddzielne problemy:

| Kierunek | Kto wybiera | Mechanizm z labu | Preferencja |
|---|---|---|---|
| AS100 → ISP | Routery AS100 | LOCAL_PREF na trasach otrzymanych od ISP | Większa wartość lepsza |
| ISP → AS100 | ISP | MED na trasach ogłaszanych do ISP | Mniejsza wartość lepsza |

#### Najważniejsze atrybuty BGP

Poniżej uproszczona kolejność typowa dla Cisco IOS, dla tras kwalifikujących się do wyboru (m.in. osiągalny NEXT_HOP). Istnieją dodatkowe reguły i opcje implementacyjne; nie jest to pełna specyfikacja wszystkich platform.

| Kolejność | Atrybut / kryterium | Które lepsze | Zasięg / uwagi |
|---:|---|---|---|
| 1 | WEIGHT | większy | lokalny router Cisco, nie rozgłaszany |
| 2 | LOCAL_PREF | większy | wspólna preferencja wewnątrz AS; domyślnie zwykle 100 |
| 3 | Lokalnie wytworzona trasa | lokalna | np. `network` |
| 4 | AS_PATH | krótszy | liczba AS w ścieżce (z wyjątkami) |
| 5 | ORIGIN | IGP `i` < EGP `e` < incomplete `?` | sposób wprowadzenia prefiksu do BGP, nie oznacza OSPF |
| 6 | MED | mniejszy | zwykle porównywany między trasami z tego samego sąsiedniego AS |
| 7 | eBGP vs iBGP | eBGP | dopiero po ważniejszych kryteriach |
| 8 | Koszt IGP do NEXT_HOP | mniejszy | tzw. hot-potato routing |
| 9+ | dodatkowe tie-breakery | zależnie od IOS | m.in. wiek ścieżki, router-id, IP sąsiada |

LOCAL_PREF nie jest tym samym co AD czy `ip ospf cost`. Dodatkowo MED nie jest kosztem OSPF — w BGP ustawiamy go poleceniem `set metric`. MED to wskazówka dla sąsiada, który może mieć nadrzędną politykę. W tym labie oba ogłoszenia trafiają do jednego ISP z tego samego AS100, więc typowo MED jest porównywany. Brak MED zwykle traktowany jest jako 0 na IOS, chyba że zmieniono ustawienia; ustaw jawnie oba MED, żeby nie pozostawiać niejednoznaczności.

### 8.5. Adresacja wewnętrzna i OSPF

PDF nie określa podziału wewnętrznego /22 ani adresów loopbacków iBGP (sugeruje 10). Poniżej przykładowy plan, dwa LAN oraz dwa łącza /30, oba w /22. Loopbacki 10.0.0.1/32 i 10.0.0.2/32 tylko w OSPF, nie w BGP. R3 będzie miał iBGP do R1 i R2 w pełnym wariancie, aby sam podejmować decyzję zgodnie z LOCAL_PREF. W PDF narysowano iBGP R1–R2; dodanie R3 do iBGP jest **uzupełnieniem** na potrzeby kompletnego wyboru ścieżki dla hostów (alternatywa z R3 tylko OSPF opisana dalej).

| Urządzenie | Port | IP |
|---|---|---|
| R1 | s0/0 do ISP | 150.0.0.1/30 |
| R1 | s0/1 do R3 | 172.20.102.1/30 |
| R1 | Lo0 | 10.0.0.1/32 |
| R2 | s0/0 do ISP | 150.0.1.1/30 |
| R2 | s0/1 do R3 | 172.20.102.5/30 |
| R2 | Lo0 | 10.0.0.2/32 |
| R3 | s0/0 do R1 | 172.20.102.2/30 |
| R3 | s0/1 do R2 | 172.20.102.6/30 |
| R3 | fa0/0 LAN1 | 172.20.100.1/24 |
| R3 | fa0/1 LAN2 | 172.20.101.1/24 |
| R3 | Lo0 (dla iBGP) | 10.0.0.3/32 |
| ISP | s0/0 do R1 | 150.0.0.2/30 |
| ISP | s0/1 do R2 | 150.0.1.2/30 |

PC1: 172.20.100.10/24, GW 172.20.100.1. PC2: 172.20.101.10/24, GW 172.20.101.1. ISP loopbacki jak w scenariuszu A.

**R1:**

```text
conf t
interface s0/0
 ip address 150.0.0.1 255.255.255.252
 no shutdown
exit
interface s0/1
 ip address 172.20.102.1 255.255.255.252
 no shutdown
exit
interface Loopback0
 ip address 10.0.0.1 255.255.255.255
exit
router ospf 1
 router-id 10.0.0.1
 network 172.20.102.0 0.0.0.3 area 0
 network 10.0.0.1 0.0.0.0 area 0
 passive-interface Loopback0
exit
end
```

**R2:**

```text
conf t
interface s0/0
 ip address 150.0.1.1 255.255.255.252
 no shutdown
exit
interface s0/1
 ip address 172.20.102.5 255.255.255.252
 no shutdown
exit
interface Loopback0
 ip address 10.0.0.2 255.255.255.255
exit
router ospf 1
 router-id 10.0.0.2
 network 172.20.102.4 0.0.0.3 area 0
 network 10.0.0.2 0.0.0.0 area 0
 passive-interface Loopback0
exit
end
```

**R3:**

```text
conf t
interface s0/0
 ip address 172.20.102.2 255.255.255.252
 no shutdown
exit
interface s0/1
 ip address 172.20.102.6 255.255.255.252
 no shutdown
exit
interface fa0/0
 ip address 172.20.100.1 255.255.255.0
 no shutdown
exit
interface fa0/1
 ip address 172.20.101.1 255.255.255.0
 no shutdown
exit
interface Loopback0
 ip address 10.0.0.3 255.255.255.255
exit
router ospf 1
 router-id 10.0.0.3
 network 172.20.100.0 0.0.3.255 area 0
 network 10.0.0.3 0.0.0.0 area 0
 passive-interface fa0/0
 passive-interface fa0/1
 passive-interface Loopback0
exit
end
```

Na R1 i R2 `show ip route` ma pokazać oba /24 LAN (OSPF) oraz zdalne loopbacki. Test `ping 10.0.0.2 source 10.0.0.1` z R1 musi działać. Nie włączaj OSPF na interfejsach do ISP.

### 8.6. eBGP i rozgłaszanie prefiksów

W tym przykładzie wybieram rozgłaszanie dwóch istniejących /24, co PDF dopuszcza (`/22 lub dokładniejsze`). Pozwala uniknąć zawsze aktywnego Null0, który mógłby ogłaszać niedostępny LAN. Jeżeli zadanie wymaga jednego /22, rozważ `aggregate-address 172.20.100.0 255.255.252.0 summary-only` po wprowadzeniu składowych prefiksów do BGP (agregat istnieje przy co najmniej jednej składowej), albo dokładną trasę Null0 ze świadomą akceptacją jej skutków.

R1:

```text
conf t
router bgp 100
 bgp router-id 10.0.0.1
 neighbor 150.0.0.2 remote-as 200
 network 172.20.100.0 mask 255.255.255.0
 network 172.20.101.0 mask 255.255.255.0
exit
end
```

R2:

```text
conf t
router bgp 100
 bgp router-id 10.0.0.2
 neighbor 150.0.1.2 remote-as 200
 network 172.20.100.0 mask 255.255.255.0
 network 172.20.101.0 mask 255.255.255.0
exit
end
```

ISP: ustaw oba porty zgodnie z tabelą oraz cztery loopbacki zgodnie z §8.1.

```text
conf t
router bgp 200
 neighbor 150.0.0.1 remote-as 100
 neighbor 150.0.1.1 remote-as 100
 network 155.0.0.0 mask 255.255.255.0
 network 155.0.1.0 mask 255.255.255.0
 network 155.0.2.0 mask 255.255.255.0
 network 155.0.3.0 mask 255.255.255.0
exit
end
```

Na ISP: `show ip bgp 172.20.100.0` — powinien otrzymać dwa kandydaty z AS_PATH 100. Bez MED nie zakładaj, że R1 wygra. Sprawdź atrybuty i tie-breakery. Oba AS_PATH mają długość 1. Możliwa decyzja według wieku ścieżki lub router-id, zależnie od warunków.

### 8.7. Route-map i MED — ruch przychodzący do AS100

Route-map to uporządkowane sekwencje `permit`/`deny`, z opcjonalnymi warunkami `match` i akcjami `set`. Dla BGP brak dopasowania do wszystkich sekwencji oznacza odrzucenie trasy. Sekwencja permit bez `match` dopasowuje wszystko. `out` jest względem routera, na którym konfigurujesz mapę, nie względem kierunku pakietów użytkownika.

R1:

```text
conf t
route-map SEND_MED permit 10
 set metric 10
exit
router bgp 100
 neighbor 150.0.0.2 route-map SEND_MED out
exit
end
clear ip bgp 150.0.0.2 soft out
```

R2:

```text
conf t
route-map SEND_MED permit 10
 set metric 100
exit
router bgp 100
 neighbor 150.0.1.2 route-map SEND_MED out
exit
end
clear ip bgp 150.0.1.2 soft out
```

Na ISP `show ip bgp 172.20.100.0` oraz `show ip route 172.20.100.10`. Kolumna Metric odpowiada MED. Oczekuj 10 przez 150.0.0.1 i 100 przez 150.0.1.1; przy zgodnych wyższych atrybutach ISP preferuje R1. R1/R2 ustawiają MED wychodzących **ogłoszeń**, by wpływać na przychodzący **ruch**. Nie myl tych kierunków.

Warto ograniczyć ogłoszenia do własnych prefiksów (np. `ip prefix-list OUR_LANS ...` + `neighbor ... prefix-list OUR_LANS out`, albo `match ip address prefix-list OUR_LANS` w mapie). W tym labie ogłaszane są własne LAN, a ISP odrzuca własny AS w AS_PATH, lecz w większej topologii filtr jest istotny.

### 8.8. iBGP po loopbackach i NEXT_HOP

Dlaczego iBGP? R1 i R2 muszą wiedzieć o trasach ISP poznanych przez drugi router. OSPF zapewnia osiągalność ich loopbacków. iBGP samo nie jest protokołem underlay.

**Etap zgodny ze slajdem: R1–R2:**

```text
! R1
router bgp 100
 neighbor 10.0.0.2 remote-as 100
 neighbor 10.0.0.2 update-source Loopback0
! R2 (na drugim routerze)
router bgp 100
 neighbor 10.0.0.1 remote-as 100
 neighbor 10.0.0.1 update-source Loopback0
```

`update-source Loopback0` wymusza źródłowy IP sesji TCP z loopbacka. Bez tego router może użyć fizycznego IP, którego druga strona nie ma jako skonfigurowanego sąsiada. Zwykłe iBGP nie wymaga `ebgp-multihop`. Gdy eBGP jest realizowane po niebezpośrednich adresach, może być potrzebne `ebgp-multihop N` (po obu stronach) oraz `update-source`; nie jest wymagane w bezpośrednich łączach tego labu.

Po zestawieniu sprawdź `show ip bgp 155.0.0.0` na R2. R1 rozgłasza przez iBGP drogę poznaną od ISP i zwykle zachowuje NEXT_HOP 150.0.0.2. R2 nie ma tej podsieci bezpośrednio, a nie ogłosiliśmy jej w OSPF. Trasa może być nieważna, nawet jeśli sesja iBGP działa.

Rozwiązanie zgodne ze slajdem:

```text
! R1
router bgp 100
 neighbor 10.0.0.2 next-hop-self
! R2
router bgp 100
 neighbor 10.0.0.1 next-hop-self
```

R1 dla odpowiednich ogłoszeń do R2 ustawia własny adres (tutaj loopback 10.0.0.1) jako NEXT_HOP. R2 zna ten adres dzięki OSPF. Symetrycznie R2 ustawia swój. Nie zmienia to automatycznie LOCAL_PREF, AS_PATH ani MED. OSPF nadal jest niezbędny do znalezienia rzeczywistej drogi do next hopa.

#### Uwaga o iBGP i routerze R3

iBGP nie przekazuje domyślnie tras poznanych od innego iBGP peer do kolejnego iBGP peer (reguła zapobiegania pętlom w obrębie AS, bo ASN się nie zmienia). Dlatego typowo stosuje się full mesh albo route reflector. Ponadto R3 jest fizycznie pośrodku między R1 i R2: gdy R2 wybiera wyjście przez R1, R3 musi umieć przekazać ten ruch dalej, inaczej możliwa jest pętla lub blackhole.

**Uzupełnienie przykładu: R3 uczestniczy w iBGP (pełna siatka 3 routerów).**

```text
! R1
router bgp 100
 neighbor 10.0.0.3 remote-as 100
 neighbor 10.0.0.3 update-source Loopback0
 neighbor 10.0.0.3 next-hop-self
! R2
router bgp 100
 neighbor 10.0.0.3 remote-as 100
 neighbor 10.0.0.3 update-source Loopback0
 neighbor 10.0.0.3 next-hop-self
! R3
router bgp 100
 bgp router-id 10.0.0.3
 neighbor 10.0.0.1 remote-as 100
 neighbor 10.0.0.1 update-source Loopback0
 neighbor 10.0.0.2 remote-as 100
 neighbor 10.0.0.2 update-source Loopback0
```

R3 zna LAN jako connected, a oba loopbacki przez OSPF. Nie ustawiamy tu `network` na R3 — LAN ogłaszają R1 i R2 na podstawie OSPF. W razie potrzeby wyłącz historyczne `synchronization` na wszystkich routerach BGP (zgodnie ze slajdem i wsparciem IOS). Po zestawieniu odśwież ogłoszenia, jeśli trzeba.

### 8.9. LOCAL_PREF — ruch wychodzący z AS100

R1 (preferowana trasa poznana od ISP):

```text
conf t
route-map FROM_ISP permit 10
 set local-preference 200
exit
router bgp 100
 neighbor 150.0.0.2 route-map FROM_ISP in
exit
end
clear ip bgp 150.0.0.2 soft in
```

R2 (niższa preferencja):

```text
conf t
route-map FROM_ISP permit 10
 set local-preference 100
exit
router bgp 100
 neighbor 150.0.1.2 route-map FROM_ISP in
exit
end
clear ip bgp 150.0.1.2 soft in
```

Soft inbound zwykle używa BGP Route Refresh, jeżeli oba końce je wspierają; starsze IOS mogą wymagać `neighbor X soft-reconfiguration inbound` ustawionego odpowiednio wcześniej albo twardego resetu sesji. R1 rozgłasza trasę z LOCAL_PREF 200 po iBGP. R2 preferuje tę trasę zamiast własnego eBGP z LOCAL_PREF 100, bo LOCAL_PREF jest wcześniej w procesie wyboru BGP niż preferencja eBGP nad iBGP. R3 również wybiera R1. Po awarii eBGP R1, R2 staje się najlepszą dostępną drogą i rozgłasza ją do R3/R1. Lokalna preferencja nie jest standardowo przesyłana do sąsiedniego AS przez eBGP.

W `show ip bgp` na R2 typowo oczekujesz najlepszego wpisu iBGP via 10.0.0.1 z LOCAL_PREF 200. W `show ip route` AD takiej trasy iBGP to 200. Nie przeczy to AD=20 dla eBGP: BGP najpierw wybiera swoją najlepszą ścieżkę na podstawie atrybutów; AD jest późniejszym porównaniem z kandydatami do globalnej RIB. Jeżeli zostawiłeś konkurencyjne statyczne /24 lub OSPF do tych samych prefiksów, globalny routing może wyglądać inaczej.

**Alternatywa, gdy R3 ma pozostać tylko OSPF (bliżej rysunku labu):** musi dostać trasy wyjściowe od R1/R2. W ograniczonym labie można wykorzystać sterowane defaulty albo selektywną redystrybucję tras BGP do OSPF. Nie stosuj dwóch bezwarunkowych defaultów, które wskazują na routery wzajemnie kierujące ruch przez R3. Przykładowy prosty wariant do testu utraty całego łącza R3–R1: R3 ma default przez R1, floating default przez R2 (AD 200); jednak nie wykryje awarii eBGP R1–ISP, jeśli jego next hop pozostaje dostępny. Pełna redundancja dla samej awarii WAN wymaga np. IP SLA/track sterującego defaultem, poprawnej redystrybucji z polityką, MPLS/enkapsulacji do wyjścia lub iBGP na R3 jak powyżej. Nie należy ogłaszać defaultów `always` bez sprawdzenia, czy istnieje działająca droga wyjściowa. Wybierz rozwiązanie zgodne z zakresem kolokwium i wymaganiami prowadzącego.

### 8.10. Testowanie redundancji

Przed awarią:

```text
! ISP
show ip bgp 172.20.100.0
show ip route 172.20.100.10
! R1/R2/R3
show ip bgp summary
show ip bgp 155.0.0.0
show ip route 155.0.0.1
show ip route 10.0.0.1
```

Z PC `tracert 155.0.0.1` — oczekuj drogi przez R3→R1→ISP. Z ISP extended traceroute do 172.20.100.10 ze źródła 155.0.0.1 — oczekuj ISP→R1→R3. Przy `traceroute` odpowiedzi ICMP mogą używać innego adresu interfejsu, a ścieżka powrotna może różnić się od wychodzącej.

Symulacja awarii na R1 (tylko w labie):

```text
conf t
interface s0/0
 shutdown
end
```

Poczekaj na zbieżność BGP/IGP. Na ISP powinien zostać next hop przez R2, na R3 trasa do ISP via 10.0.0.2. Powtórz ping i traceroute. Następnie `no shutdown` i sprawdź powrót preferencji R1. Nie obiecuj zerowego czasu przełączenia: zależy m.in. od detekcji awarii i timerów. Testuj oddzielnie awarię WAN oraz wewnętrznego łącza OSPF — to inne przypadki.

### 8.11. Jak czytać `show ip bgp`

```text
   Network          Next Hop        Metric LocPrf Weight Path
*> 155.0.0.0/24     150.0.0.2           0         0 200 i
```

`*` valid, `>` best, `i` w kolumnie statusu może oznaczać trasę internal (iBGP), natomiast końcowe `i` w AS_PATH to ORIGIN IGP. `r` może oznaczać RIB-failure (np. lepsze AD konkurencyjnego protokołu). W `show ip bgp summary` liczba w kolumnie State/PfxRcd oznacza zwykle Established i liczbę otrzymanych prefiksów. `0` to nadal zestawiona sesja bez przyjętych prefiksów; `Idle`, `Active`, `Connect`, `OpenSent`, `OpenConfirm` to inne stany. Active nie znaczy, że sesja działa.

| Problem | Sprawdź |
|---|---|
| Idle/Active | IP peer, remote-as, TCP 179, routing do loopbacka, update-source, ACL |
| Established, 0 prefiksów | `network` i dokładny prefiks w RIB, filtry, rodzina adresowa |
| Prefiks jest, ale nieważny | NEXT_HOP i jego osiągalność, next-hop-self |
| Trasa BGP najlepsza, brak w RIB | AD / konkurencyjna trasa, RIB-failure |
| Zły kierunek ruchu | LOCAL_PREF in, MED out, route-map, odświeżenie ogłoszeń, trasa na routerze tranzytowym |
| Nie przełącza się po awarii | stan eBGP, OSPF, trasy składowe/agregat, default bez trackingu |

---

## 9. Zadania łączone i egzamin próbny

Poniższe zadania są autorskimi ćwiczeniami opartymi na dostarczonych instrukcjach, a nie informacją o rzeczywistej treści kolokwium. Spróbuj najpierw rozwiązać je samodzielnie, następnie sprawdź odpowiedź.

### 9.1. GRE + OSPF + PAT: oddziały i wspólny Internet

**Treść:** Masz topologię z labu NAT/GRE (rozdział 3). Hosty w obu LAN mają korzystać z PAT do sieci publicznej. Sieci prywatne mają się komunikować przez GRE. Zamiast tras statycznych do zdalnego LAN użyj OSPF przez GRE.

**Rozwiązanie:** Najpierw wykonaj §3.3–3.4. Usuń wyłącznie statyczne trasy do LAN przez tunel, pozostaw fizyczny routing WAN. Następnie:

```text
! R-L
no ip route 10.0.2.0 255.255.255.0 Tunnel0
router ospf 1
 router-id 1.1.1.1
 network 10.0.1.0 0.0.0.255 area 0
 network 10.0.42.0 0.0.0.255 area 0
 passive-interface fa0/0
exit
! R-P
no ip route 10.0.1.0 255.255.255.0 Tunnel0
router ospf 1
 router-id 2.2.2.2
 network 10.0.2.0 0.0.0.255 area 0
 network 10.0.42.0 0.0.0.255 area 0
 passive-interface fa0/0
exit
```

Polecenia obu routerów wykonuj oddzielnie w trybie konfiguracji. Nie obejmuj OSPF sieci publicznej. Oczekuj Full przez Tunnel0 i trasy OSPF do zdalnego LAN. Ping między hostami ma działać, w przechwyceniu WAN widzisz GRE. Ping z PC do PC-OBS powinien tworzyć wpis PAT. Ping do prywatnego oddziału ma przechodzić przez tunel, nie PAT.

### 9.2. Dodaj IPsec do działającego GRE + OSPF

**Treść:** Zabezpiecz poprzednią topologię GRE. Nie zmieniaj adresów tunelu ani OSPF.

**Rozwiązanie:** Na obu routerach dodaj uzgodniony IKE i profil; na R-L wpisz peer 200.0.0.2, na R-P 200.0.0.1. Przykład dla R-L, na R-P zmienia się tylko adres peer:

```text
crypto isakmp key LAB_PSK address 200.0.0.2
crypto isakmp policy 100
 authentication pre-share
 encryption aes
 group 5
 hash sha
exit
crypto ipsec transform-set SEC esp-aes esp-sha-hmac
 mode tunnel
exit
crypto ipsec profile SEC_PROF
 set transform-set SEC
exit
interface Tunnel0
 tunnel protection ipsec profile SEC_PROF
exit
```

Jeżeli ACL outside z poprzedniego labu ma pozostać, pamiętaj, że zaszyfrowane GRE jest widoczne jako ESP lub UDP 4500, a negocjacje jako UDP 500. Oryginalna ACL ma `permit ip any any`, więc te protokoły już są dopuszczone. Przy restrykcyjnej ACL dopisz odpowiednie reguły przed końcowym deny. Po włączeniu ochrony zwykły GRE nie powinien być akceptowaną alternatywną drogą między peerami, jeśli zadanie wymaga bezwzględnego szyfrowania.

Wygeneruj ruch przez tunel i zobacz, czy OSPF osiąga Full po obu stronach oraz czy liczniki ESP rosną. Wireshark na WAN ma pokazać ESP zamiast jawnego GRE. Hosty mają nadal korzystać z PAT dla ruchu zewnętrznego.

### 9.3. Policy-based IPsec + PAT: wyjątek NAT dla VPN

**Treść:** Na R1 z labu IPsec #1 działa także PAT na porcie WAN. Ruch do zdalnego prywatnego LAN musi być szyfrowany bez translacji; pozostały ruch do sieci publicznej ma być tłumaczony.

**Idea:** W klasycznym IOS ruch inside→outside jest zwykle tłumaczony przed zastosowaniem policy-based IPsec. Jeżeli NAT zmieni źródło 10.1.0.2 na 150.0.0.1, pakiet nie pasuje do crypto ACL z prywatnym źródłem. Wyklucz ruch VPN z NAT. To nie jest to samo co ACL firewalla.

```text
! R1 — uzupełnienie scenariusza #1, jeśli nie ma już kolidującej reguły PAT
interface fa0/0
 ip nat inside
exit
interface s0/0
 ip nat outside
exit
ip access-list extended NAT_SELECT
 deny ip 10.1.0.0 0.0.0.3 10.2.0.0 0.0.0.3
 permit ip 10.1.0.0 0.0.0.3 any
exit
ip nat inside source list NAT_SELECT interface s0/0 overload
```

Na R3 analogicznie, zamień źródło z celem, użyj własnego WAN. Jeśli wcześniej masz np. `ip nat inside source list 1 interface s0/0 overload`, usuń starą regułę (w razie potrzeby wyczyść aktywne translacje), by obie nie obejmowały tego samego ruchu. W zależności od IOS/typu NAT wymagany może być wariant z route-map. Crypto ACL nadal ma `permit` dla VPN; NAT ACL ma `deny` dla tego samego ruchu. Sprawdź `show ip nat translations` i `show crypto ipsec sa` dla dwóch rodzajów testu.

### 9.4. VPDN + połączenie site-to-site: dostęp zdalny do drugiego oddziału

**Treść:** R2 przyjmuje L2TP/IPsec jak w rozdziale 5. R2 jest też połączony chronionym tunelem GRE/IPsec z innym oddziałem (np. sieć 10.2.10.0/24). Klienci z puli 10.4.10.0/24 mają dostęp do tego oddziału.

**Rozwiązanie koncepcyjne:** Nie wystarczy samo zestawienie L2TP. Po odszyfrowaniu klienta R2 traktuje jego pakiety jak normalny ruch IP. Musi mieć trasę do 10.2.10.0/24 przez site-to-site Tunnel0, zdalny oddział musi mieć trasę powrotną do puli klientów przez swój Tunnel0. Klient musi mieć trasę do drugiego LAN przez VPN. Wybierz różne podsieci i adresy peer; jeżeli ten sam fizyczny interfejs obsługuje VPDN i `tunnel protection`, sprawdź, czy IOS wspiera ich współistnienie. Stary profil VPDN może ograniczać obsługiwane kombinacje.

```text
! R2 — po zbudowaniu poprawnego tunelu site-to-site
ip route 10.2.10.0 255.255.255.0 Tunnel0
! Zdalny router — kierunek powrotny
ip route 10.4.10.0 255.255.255.0 Tunnel0
```

Przy policy-based site-to-site zamiast trasy przez Tunnel0 wymagane są dodatkowe lustrzane selektory IPsec obejmujące pulę 10.4.10.0/24 ↔ zdalny LAN oraz właściwy routing. Jeśli na tym samym R2 jest NAT, uwzględnij wyjątki. Sprawdź obie SA oddzielnie; licznik L2TP/IPsec nie dowodzi, że drugi odcinek jest szyfrowany.

### 9.5. BGP + PAT + filtr prefiksów

**Treść:** W scenariuszu §8.1–8.2 ISP ma znać tylko pulę 200.0.0.224/29, a nie 172.20.100.0/24 ani inne trasy. Nie można zepsuć PAT.

**Rozwiązanie na R1:** pozostaw routing do LAN, ogłoszenie i trasę puli NAT, usuń ogłoszenie prywatne i dodatkowo wymuś politykę outbound.

```text
ip prefix-list PAT_ONLY seq 10 permit 200.0.0.224/29
router bgp 100
 no network 172.20.100.0 mask 255.255.255.0
 neighbor 150.0.0.2 prefix-list PAT_ONLY out
exit
```

`clear ip bgp 150.0.0.2 soft out` w EXEC. Na ISP `show ip bgp`, `show ip route 200.0.0.225`; na R1 `show ip nat translations`. ACL zastosowana na fizycznym porcie nie zastąpi filtra ogłoszeń. Nie usuwaj `ip route 200.0.0.224 255.255.255.248 Null0`, dopóki nie zapewnisz innego poprawnego źródła dokładnej trasy do puli.

### 9.6. Dwa ISP / dwa wyjścia i tunel odporny na awarię

**Treść:** Zapewnij IPsec między oddziałami nawet po awarii podstawowego łącza, stosując routing dynamiczny albo zapasowe trasy statyczne.

**Rozwiązanie:** Oddziel routing transportowy od routingu prywatnego. W underlay zapewnij dwie drogi do stabilnych adresów loopback peerów (§4.7). W overlay kieruj prywatne LAN do Tunnel0 (statycznie lub OSPF przez GRE). Jeżeli transport wykorzystuje BGP, polityka BGP wybiera drogę do peer loopbacka, a nie zastępuje tunelu IPsec. W kontrolowanej topologii ogłaszaj tylko prefiksy rzeczywiście potrzebne do osiągalności peerów, z odpowiednim filtrem. Nie rozgłaszaj przez overlay loopbacka, do którego prowadzi tunel. Zmiana ścieżki underlay nie musi zmienić endpointów SA. Jeśli zadanie łączy NAT i failover, pamiętaj, że translacje są stanem lokalnego routera — zwykły failover BGP nie przenosi aktywnych sesji PAT na drugi router.

### 9.7. Egzamin próbny: 60–90 minut

**Etap A (10 min):** Z kartki rozpisz IP/maski/bramy, porty, AS i role urządzeń. Skonfiguruj adresację oraz routing fizyczny. Pokaż ping między WAN.

**Etap B (15 min):** Zbuduj PAT dla LAN do publicznego hosta i GRE między LAN. Pokaż translację, tunelowy ping i trasę do zdalnego LAN.

**Etap C (15 min):** Zabezpiecz GRE przez IPsec profile, ustaw OSPF nad tunelem (usuń statyczne LAN routes). Pokaż Full i liczniki ESP rosnące po pingu PC→PC.

**Etap D (20 min):** W osobnej topologii z BGP2 ustaw eBGP, iBGP przez loopbacki, next-hop-self, MED i LOCAL_PREF. Udowodnij preferencję R1 w obu kierunkach, wyłącz WAN R1 i sprawdź failover.

**Etap E (10–20 min, osobna topologia):** Zbuduj VPDN z lokalnym użytkownikiem, pulą, CHAP, L2TP/IPsec i blokadą bezpośredniego dostępu. Jeśli czas pozwala, dodaj RADIUS i DNS. Pokaż sesję, przydzielony adres i test dostępu przed/po VPN.

Nie wszystkie te etapy muszą wystąpić w jednym zadaniu na kolokwium. Traktuj to jako powtórkę całego zakresu. Zapisuj konfigurację etapami i po każdym etapie odnotuj, co faktycznie działa.

---

## 10. Ściąga i diagnostyka

### 10.1. Co wpisać, gdy widzisz polecenie w zadaniu?

| Wymóg | Minimalna idea konfiguracji |
|---|---|
| Nadaj IP na porcie | `int ...` → `ip address IP MASKA` → `no shut` |
| Ustaw default | `ip route 0.0.0.0 0.0.0.0 NEXT_HOP` |
| Default zapasowy | to samo, z większym AD na końcu |
| OSPF | `router ospf 1` → `network IP WC area X` |
| PAT na adresie portu | `ip nat inside/outside` + ACL + `ip nat inside source list N interface WAN overload` |
| PAT z puli | `ip nat pool NAZWA START END netmask MASKA` + `ip nat inside source list N pool NAZWA overload` |
| Port forwarding | `ip nat inside source static tcp IP_L PORT_L IP_G PORT_G extendable` |
| Tunel GRE | `int Tunnel0` + IP, source, destination, mode + routing |
| Zabezpiecz LAN wg ACL | IKE + crypto ACL lustrzana + transform-set + crypto map na WAN |
| Zabezpiecz cały Tunnel0 | IKE + transform-set + ipsec profile + `tunnel protection ipsec profile ...` |
| Remote access Windows | `vpdn enable`, grupa, Virtual-Template, CHAP, pool, transport IPsec, profil L2TP |
| RADIUS | `aaa new-model` + `radius-server host ...` + listy AAA + PPP w Virtual-Template |
| DNS | `ip dns server`, `ip host nazwa IP` (+ strefa wg labu) |
| eBGP | `router bgp ASN` + `neighbor IP remote-as INNY_ASN` |
| iBGP | `neighbor IP remote-as WŁASNY_ASN` + loopback/update-source |
| Ogłoś prefiks BGP | `network SIEC mask MASKA` + dokładna trasa w RIB |
| Ogranicz tranzyt AS | `neighbor IP distribute-list N out` lub prefix-list out |
| Ustaw przychodzący ruch przez R1 | `route-map ...` + `set metric N` (R1 mniej) + `neighbor ISP route-map ... out` |
| Ustaw wychodzący ruch przez R1 | `set local-preference N` (R1 więcej) + `neighbor ISP route-map ... in` + iBGP |
| Napraw next hop iBGP | `neighbor IP next-hop-self` na routerze rozgłaszającym |
| TFTP | `copy running-config tftp:` |
| SPAN | `monitor session 1 source interface ... both` + `... destination interface ...` |

### 10.2. Protokoły i porty do zapamiętania

| Protokół | Numer / transport |
|---|---|
| ICMP | IP 1 (bez portów TCP/UDP) |
| GRE | IP 47 |
| ESP | IP 50 |
| AH | IP 51 |
| OSPF | IP 89 |
| IKE/ISAKMP | UDP 500 |
| NAT-T | UDP 4500 |
| L2TP | UDP 1701 (w labie chronione przez IPsec) |
| BGP | TCP 179 |
| RADIUS auth | UDP 1812 |
| RADIUS accounting | UDP 1813 |
| DNS | UDP/TCP 53 |
| TFTP | UDP 69 (początkowe żądanie) |
| HTTP | TCP 80 |

### 10.3. Diagnostyka — zawsze od dołu

1. **Fizyczne porty:** `show ip int brief`, `show interfaces`, sprawdź kabel/DCE/clocking, IP i maski.
2. **Lokalny sąsiad:** ping bezpośredniego next hopa. Jeśli nie działa, nie zmieniaj BGP/IKE w ciemno.
3. **Trasy:** `show ip route CEL`, sprawdź również trasę powrotną i źródło pingu. Pamiętaj o longest prefix match.
4. **ACL:** `show access-lists`, `show ip interface PORT` — sprawdź, gdzie jest zastosowana i w którą stronę; liczniki dopasowań.
5. **IGP:** `show ip ospf neighbor`, `show ip route ospf`.
6. **BGP:** `show ip bgp summary` → `show ip bgp PREFIKS` → NEXT_HOP → RIB. Sprawdź dokładną maskę przy `network`.
7. **NAT:** `show ip nat translations`, `show ip nat statistics` po ruchu z rzeczywistego hosta.
8. **Tunel:** `show int Tunnel0`, ping z tunelowego IP, sprawdź trasę do publicznego endpointa.
9. **IPsec:** wygeneruj ruch zgodny z selektorem lub przez Tunnel0; `show crypto isakmp sa` i `show crypto ipsec sa`. Liczniki sprawdzaj przed i po, nie tylko stan pojedynczego odczytu.
10. **VPDN:** `show vpdn session`, `show ip local pool PULA`, `show ip interface brief`, Windows `ipconfig /all`, `route print`.
11. **Usługa:** DNS/RADIUS/TFTP — test IP, port/protokół, logi usługi, firewall hosta.

### 10.4. Objaw → najbardziej prawdopodobny błąd → działanie

| Objaw | Możliwy błąd | Co zrobić |
|---|---|---|
| PC nie pinguje bramy | Zła maska, port down, VLAN, host firewall | Sprawdź IP, port i połączenie lokalne |
| Router pinguje WAN peer, PC nie pinguje zdalnego PC | Brak drogi do LAN albo powrotnej, ACL | `show ip route` na obu końcach, ping ze źródłem LAN |
| Tunel up/up, zdalny LAN niedostępny | Brak trasy LAN do Tunnel0, peer niedostępny | Test tunelowego IP, routing do LAN i peer |
| Tunnel flapping/recursive routing | Endpoint osiągany przez własny tunel | Skieruj jego /32 przez underlay, nie ogłaszaj endpointa w overlay |
| Ping działa, brak ESP | Ruch nie pasuje do crypto ACL albo omija Tunnel0 | Extended ping, sprawdź ACL i trasę, przechwyć WAN |
| Brak IKE SA | Brak ruchu wyzwalającego, PSK/proposal, ACL, routing | Ping PC→PC, porównaj policy i peer |
| IKE SA istnieje, IPsec SA brak | Transform-set/mode/selektory różne | Porównaj fazę 2, odwróć ACL, clear SA i test |
| Encrypt rośnie, decrypt nie | Problem po drugiej stronie, trasa powrotna, ACL | Sprawdź liczniki i RIB na zdalnym routerze |
| VPN po dodaniu NAT przestaje działać | NAT zmienia prywatne źródło przed crypto ACL | Wyjątek NAT dla ruchu VPN (§9.3) |
| PAT nie tworzy wpisów | Złe inside/outside, ACL, ruch z routera | Test z PC, sprawdź ACL i porty |
| PAT jest, odpowiedzi nie wracają | ISP nie zna puli globalnej | Ogłoś pulę w BGP, sprawdź RIB ISP |
| ISP nie dostaje ogłoszenia /29 | Brak dokładnej trasy /29 | Utwórz właściwe źródło prefiksu, np. Null0 w labie |
| ISP1 widzi ISP2, mimo że firma ma być non-transit | Brak filtra out na HQ | Filtruj oba sąsiedztwa i odśwież BGP |
| iBGP działa, lecz trasy nieużyteczne | NEXT_HOP nieosiągalny | OSPF do loopbacków i next-hop-self |
| MED poprawny, ruch z AS100 wychodzi R2 | MED wpływa na drugi kierunek | LOCAL_PREF + pełna droga przez routery wewnętrzne |
| Po zmianie route-map stary wynik | Brak ponownej aplikacji polityki | Soft clear in/out na właściwym peerze |
| Windows publiczny IP działa, VPN nie | Błąd IKE/CHAP/trybu transportowego | Sprawdź fazy i logi etapami |
| Virtual-Template down/down | To szablon | Sprawdź Virtual-Access i `show vpdn session` |
| RADIUS nie używa lokalnego użytkownika mimo `local` | Access-Reject, a nie timeout | Użyj poprawnych danych RADIUS albo świadomie zmień politykę |
| Po VPN IP działa, DNS nie | Brak DNS przy IPCP lub zły rekord | `ipconfig /all`, `nslookup NAZWA DNS_IP` |

### 10.5. Bezpieczne operacje podczas labu

```text
show running-config
show startup-config
show running-config | section router bgp
show running-config | include ip nat
show ip protocols
copy running-config startup-config
```

Filtry `| section/include` zależą od wersji. Zapisz konfigurację po udanym etapie; nie kasuj jej przed zrobieniem kopii. Polecenia `clear ip bgp *`, `clear crypto sa`, `clear ip ospf process`, `clear ip nat translation *`, `shutdown` mogą przerwać działające połączenia — używaj celowo na stanowisku. Nie resetuj routera, jeżeli potrzebujesz tylko ponownie negocjować jedną sesję. Przy zmianach na zdalnym routerze uważaj na odcięcie sesji administracyjnej przez ACL lub AAA.

---

## 11. Pytania kontrolne i plan nauki

### 11.1. Odpowiedz bez zaglądania do rozdziałów

1. Czym różnią się `router ospf 1`, `area 0`, `router bgp 100` i `remote-as 200`?
2. Jaka jest maska i wildcard /29? Jakie adresy hostów obejmuje 200.0.0.224/29?
3. Co robi `network` w OSPF, a co w BGP? Dlaczego BGP nie ogłasza sieci mimo komendy `network`?
4. Po co są `ip nat inside` i `ip nat outside`? Co dodaje `overload`?
5. Czy `deny` w NAT ACL blokuje pakiet? Czy `deny` w crypto ACL blokuje pakiet?
6. Jakie adresy należy umieścić w `tunnel destination`, a jakie na `ip address` Tunnel0?
7. Dlaczego GRE nie jest szyfrowany i dlaczego może przenosić OSPF?
8. Jak różnią się IKE SA i IPsec SA? Co oznacza SPI?
9. Kiedy użyć transport, a kiedy tunnel mode? Jakie algorytmy zastosowano w obu scenariuszach IPsec?
10. Jak wygląda odwrotna ACL 177 z drugiej strony?
11. Dlaczego ping w scenariuszu #2 może działać, choć nie ma zaszyfrowanych pakietów?
12. Co zrobić, jeśli NAT i policy-based IPsec kolidują?
13. Jak sprawdzić, że IPsec rzeczywiście szyfruje ruch?
14. Czym różnią się Virtual-Template i Virtual-Access? Co robi `ip unnumbered`?
15. Dlaczego VPDN potrzebuje zarówno PSK, jak i loginu/hasła?
16. Jaką metodę PPP wybrano w Windows? Jaką rolę ma RADIUS secret?
17. Kiedy `group radius local` użyje lokalnej bazy?
18. Po co `next-hop-self` i `update-source Loopback0` w iBGP?
19. Jak ustawić non-transit AS? Dlaczego filtrujemy `out`?
20. Który atrybut ustawia trasę wychodzącą z AS, który przychodzącą i w którą stronę przypina się route-map?
21. Dlaczego AD eBGP 20 nie oznacza, że eBGP zawsze wygra z iBGP w samym procesie BGP?
22. Czy floating static route wykryje awarię odległego segmentu, gdy lokalny port nadal działa?
23. Dlaczego trzeba zapewnić routing na R3 w scenariuszu BGP2, mimo że sesja iBGP R1–R2 działa?
24. Co trzeba zrobić, żeby ISP znał globalną pulę PAT, ale nie znał prywatnego LAN?
25. Jak odróżnić błędy DNS od błędów routingu?

### 11.2. Odpowiedzi skrócone

1. Lokalny proces OSPF, obszar OSPF, własny ASN, ASN sąsiada.
2. 255.255.255.248, 0.0.0.7, hosty .225–.230.
3. OSPF aktywuje lokalne interfejsy; BGP wprowadza istniejący dokładny prefiks z RIB. Brak dokładnej trasy lub filtr/rodzina adresowa.
4. Oznaczają strony translacji. Overload umożliwia współdzielenie globalnego IP przez wiele sesji.
5. Nie; wyklucza z translacji. Nie; wyklucza z ochrony przez tę mapę. Firewall to odrębna rola.
6. Destination = underlay peer, IP interfejsu = overlay.
7. GRE tylko kapsułkuje, potrafi przenosić multicast i tworzy logiczne łącze.
8. IKE SA chroni negocjację; IPsec SA chroni dane, jest jednokierunkowa. SPI identyfikuje SA u odbiorcy.
9. Tunnel: całe oryginalne IP wewnątrz, transport: payload IP. #1 domyślnie DES/SHA/DH5 IKE i ESP-AES; #2 AES/DH5 IKE i ESP-AES/SHA-HMAC; L2TP transport 3DES/SHA/DH2 (IKE) i ESP-3DES/SHA-HMAC.
10. Źródło 10.2.0.0 wildcard 0.0.0.3, cel 10.1.0.0 wildcard 0.0.0.3.
11. Stare trasy prowadzą przez sieć publiczną, a profil chroni ruch faktycznie wchodzący do tunelu.
12. Wyjątek NAT dla ruchu VPN w ACL/regule NAT, zgodny z platformą.
13. Rosnące encrypt/decrypt oraz encaps/decaps po celowym ruchu, ESP na WAN, poprawne selektory.
14. Szablon kontra dynamiczny interfejs sesji; unnumbered pożycza lokalne IP z innego interfejsu.
15. PSK uwierzytelnia IKE, CHAP uwierzytelnia użytkownika PPP.
16. CHAP; RADIUS secret uwierzytelnia/chroni wymianę NAS–serwer i nie jest hasłem VPN.
17. Po niedostępności/błędzie RADIUS, nie po normalnym odrzuceniu danych.
18. Next-hop-self ustawia osiągalny next hop; update-source wskazuje źródło TCP na loopbacku.
19. Ogłaszać wyłącznie własne prefiksy do obu ISP; out to kierunek ogłoszeń od naszego AS.
20. LOCAL_PREF większy, route-map od ISP `in`; MED mniejszy, route-map do ISP `out`.
21. BGP najpierw stosuje atrybuty swojej ścieżki; AD jest używana w wyborze źródła trasy do RIB.
22. Nie zawsze. Potrzeba wykrycia niedostępności next hopa, IGP albo monitoringu/track.
23. Przesyłanie pakietu jest hop-by-hop; R3 musi mieć własną poprawną drogę, np. z iBGP lub sterowanego IGP/defaultu.
24. Dokładna trasa /29, BGP network /29, NAT pool overload, wycofanie prywatnego ogłoszenia i filtr outbound.
25. Ping IP vs `nslookup nazwa DNS_IP`; sprawdź trasę, przypisany DNS i logi/usługę.

### 11.3. Kolejność nauki, jeśli masz niewiele czasu

1. **Fundament:** /30, /29, /22, maska vs wildcard, porty, static/default i ACL. Bez tego każda konfiguracja będzie zgadywaniem.
2. **NAT i GRE:** odtwórz dwa routery, PAT, tunel i SPAN. Naucz się diagnozować z PC, nie tylko z routera.
3. **IPsec:** napisz z pamięci oba warianty, porównaj crypto map i profile, sprawdź liczniki. Dodaj OSPF nad GRE.
4. **BGP/OSPF:** przećwicz `network`, dokładny prefiks, iBGP i next-hop-self, politykę non-transit. W BGP2 samodzielnie wymuś preferencję obu kierunków.
5. **VPDN:** naucz się kolejności pula → Virtual-Template → VPDN → IKE/ESP → crypto map/profile → Windows → test → RADIUS/DNS. To więcej pamięciowych komend niż w pozostałych zadaniach.
6. **Powtórka:** odtwórz przynajmniej jeden lab bez kopiowania gotowych bloków. Celowo wprowadź jeden błąd (maskę, kierunek ACL, next hop, PSK) i zdiagnozuj go w rozsądnej kolejności.

**Co pokazać prowadzącemu:** konfigurację istotną dla zadania, poprawny stan sąsiadów, odpowiednie prefiksy w RIB/BGP, wyniki pingów i traceroute, liczniki translacji/kryptografii lub sesje VPDN, a dla redundancji test awarii i przywrócenia. Nie ograniczaj dowodu do jednego działającego pingu.

---

## 12. Materiały źródłowe i założenia

Skrypt opracowano na podstawie wszystkich pięciu załączników (łącznie 26 stron PDF):

| Źródło | Strony | Zakres |
|---|---:|---|
| `vpn_inf1920_lab01_nat_gre_v1.0.pdf` | 1–3 | Adresacja, NAT overload, GRE, SPAN, port forwarding, ACL |
| `vpn_inf2526_lab02-IPSec-site_to_site.pdf` | 1–8 | IKE, crypto ACL, crypto map, ESP, SA, profil IPsec, Tunnel0, floating route, loopbacki |
| `vpn_inf2526_lab03-VPDN.pdf` | 1–11 | L2TP/IPsec, PPP/CHAP, pula, Windows, Virtual-Access, RADIUS, DNS |
| `vpn_inf1314_lab3-cw2-BGP1 (1).pdf` | 1–2 | eBGP, OSPF area 100, non-transit AS, distribute-list |
| `vpn_inf1314_lab4-BGP2 (2).pdf` | 1–2 | BGP+PAT, TFTP, iBGP, MED, LOCAL_PREF, next-hop-self, redundancja |

Oryginalne nazwy map/profili, wartości kluczy i topologie zachowano tam, gdzie podają je slajdy. Teoria protokołów, pełne konfiguracje symetryczne, uzupełnione adresy, routing powrotny, przykłady diagnostyki i zadania łączone są rozwinięciami dydaktycznymi. W szczególności: wariant BGP2 z iBGP na R3 jest autorskim uzupełnieniem, a nie wymaganiem PDF; wariant BGP2 z PAT ma przykładowy podział /24 i statyczny agregat Null0; VPDN używa przykładowej grupy 10 oraz ACL odtworzonej na podstawie opisu celu. W labie IPsec podano na ostatnim slajdzie scenariusza #2 trasę /24 do hosta z LAN /30 — w skrypcie użyto precyzyjnego /30 i wyjaśniono różnicę. Nazwy interfejsów zależą od sprzętu. Polecenia nie były wykonane na fizycznym IOS, a starsze konstrukcje VPDN i kryptografia wymagają zgodnego obrazu laboratoryjnego.

---

**Najkrótsza reguła do zapamiętania:** adresacja → routing underlay → sąsiedztwo/tunel → polityka (ACL/NAT/BGP) → routing overlay → test danych w obu kierunkach i liczniki → zapis konfiguracji.
