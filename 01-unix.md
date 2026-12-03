# Wprowadzenie do systemu UNIX

Pytania 1–9 | semestr 1 | wspólne dla wszystkich ścieżek

Źródło pytań: `pytania_na_egzamin_dyplomowy_inzynierski.pdf`, s. 1. Odpowiedzi są opracowaniem dydaktycznym, nie oficjalnym kluczem AGH. Przykłady administracyjne dotyczą przede wszystkim GNU/Linux; inne Uniksy mogą się różnić. Polecenia modyfikujące system należy wykonywać w testowej maszynie wirtualnej.

## Spis pytań

1. PAM
2. System plików
3. ACL
4. Quota
5. Zmiana kontekstu i trybu
6. Priorytety procesów
7. Sygnały
8. LDAP
9. Kerberos

---

## 1. Do czego służy system PAM? Jaka jest zasada działania, elementy składowe i podstawy konfiguracji?

### Odpowiedź na egzamin

PAM (Pluggable Authentication Modules) jest modularnym mechanizmem obsługi uwierzytelniania i powiązanych czynności związanych z dostępem użytkownika do systemu. Oddziela aplikacje, np. `login`, `sudo` i `sshd`, od konkretnych metod weryfikacji tożsamości. Aplikacja używa biblioteki PAM, która według konfiguracji danej usługi uruchamia stos modułów. Moduły mogą sprawdzać hasło lokalne, korzystać z usług katalogowych, wymagać dodatkowego składnika uwierzytelnienia, sprawdzać ważność konta, zmieniać hasło oraz przygotowywać sesję. Konfiguracja Linux-PAM znajduje się zwykle w `/etc/pam.d/` lub `/etc/pam.conf`. Reguły określają typ operacji, sposób interpretacji wyniku modułu, moduł i jego argumenty.

### Jak to działa?

```mermaid
flowchart LR
    U[Użytkownik] --> A[login / sudo / sshd]
    A --> P[Biblioteka libpam]
    P --> C[Polityka danej usługi]
    C --> M1[pam_unix]
    C --> M2[pam_sss]
    C --> M3[Inne moduły]
    M1 --> R[Wynik]
    M2 --> R
    M3 --> R
    R --> A
```

Aplikacja inicjuje transakcję `pam_start()`, wywołuje odpowiednie funkcje (np. `pam_authenticate()`, `pam_acct_mgmt()`, `pam_open_session()`), a na końcu `pam_end()`. Moduły komunikują się z użytkownikiem za pomocą mechanizmu conversation udostępnionego przez aplikację. Nie każda aplikacja korzysta z PAM i nie każda wywołuje wszystkie fazy.

| Grupa | Funkcja | Przykład |
|---|---|---|
| `auth` | Weryfikacja tożsamości, ustanawianie poświadczeń | sprawdzenie hasła, MFA |
| `account` | Ocena, czy konto może skorzystać z usługi | termin ważności konta, ograniczenia czasowe |
| `password` | Aktualizacja tokenu uwierzytelniania | zmiana hasła, polityka jakości |
| `session` | Czynności przy otwarciu/zamknięciu sesji | limity zasobów, rejestrowanie zdarzeń |

Przykładowy, celowo uproszczony fragment `/etc/pam.d/nazwa-uslugi`:

```text
auth     required    pam_unix.so
account  required    pam_unix.so
session  required    pam_limits.so
```

To nie jest pełna polityka produkcyjna. W `/etc/pam.conf` dodatkowe pierwsze pole określa usługę. W katalogu `pam.d` rolę tę pełni nazwa pliku.

| Flaga sterująca | Znaczenie |
|---|---|
| `required` | Błąd oznacza ostateczne niepowodzenie; kolejne moduły nadal są wywoływane |
| `requisite` | Błąd natychmiast kończy przetwarzanie stosu niepowodzeniem |
| `sufficient` | Sukces może natychmiast zakończyć stos sukcesem, jeśli wcześniej nie zawiódł wymagany moduł; błąd nie jest sam w sobie rozstrzygający |
| `optional` | Wynik zwykle nie rozstrzyga, chyba że jest jedynym istotnym wynikiem |

Istnieją też `include`, `substack` oraz rozszerzona składnia `[success=... default=...]`. Kolejność reguł ma znaczenie. Niepoprawny stos może zablokować dostęp administracyjny.

### Praktyka i ciekawostki

- `pam_unix.so` obsługuje tradycyjne lokalne konta, a `pam_sss.so` może pośredniczyć przez SSSD do LDAP/AD/Kerberos.
- `/etc/passwd` przechowuje m.in. UID, GID i powłokę; hashe lokalnych haseł są zwykle w chronionym `/etc/shadow`.
- PAM nie jest bazą użytkowników. NSS (Name Service Switch) odpowiada m.in. za rozwiązywanie nazw użytkowników na UID; `getent passwd` pokazuje dane dostępne przez NSS.
- PAM może sprawdzić poprawność hasła, ale użytkownik nadal nie musi mieć prawa do konkretnej operacji. To różnica między uwierzytelnianiem a autoryzacją.

### Dopytania komisji

**Dlaczego `required` nie przerywa od razu?** Pozwala wykonać resztę stosu, co może utrudnić rozpoznawanie, na którym etapie wystąpił błąd.

**Czy trzeba rekompilować SSH, aby zmienić metodę uwierzytelniania?** Nie, jeśli SSH korzysta z PAM w danym scenariuszu i istnieje właściwy moduł. Zmiana polityki odbywa się w konfiguracji.

**Pułapka:** PAM nie zastępuje uprawnień systemu plików i nie gwarantuje, że każda forma logowania SSH przechodzi przez grupę `auth` PAM.

---

## 2. Podaj definicję systemu plików. Opisz podstawowe elementy uniksowego systemu plików.

### Odpowiedź na egzamin

System plików to sposób organizowania, przechowywania, wyszukiwania oraz udostępniania danych i metadanych w postaci plików i katalogów. Typowy dyskowy system plików UNIX zawiera struktury opisujące cały system plików (superblok), i-węzły (inode), bloki danych, katalogi mapujące nazwy na numery i-węzłów oraz struktury zarządzania wolną przestrzenią. Linux udostępnia różne systemy plików przez wspólną warstwę VFS. Systemy plików są montowane w jednym hierarchicznym drzewie zaczynającym się od `/`.

### Model logiczny

```text
katalog /home/ala/
  raport.txt ────┐
  kopia.txt ─────┴──> inode 741
                       UID, GID, mode, rozmiar, czasy,
                       liczba dowiązań, mapowanie bloków
                              |
                              v
                         bloki danych
```

- **Superblok**: informacje o rozmiarze i parametrach systemu plików, jego stanie i strukturach zarządzających.
- **Inode**: tożsamość obiektu w obrębie systemu plików oraz jego metadane; typ, właściciel, prawa, czasy i informacja o przechowywaniu zawartości. Zwykle nie zawiera nazwy pliku.
- **Katalog**: specjalny obiekt odwzorowujący nazwy na i-węzły. Wpis katalogowy nie jest tym samym co inode.
- **Bloki danych**: przechowują zawartość plików i inne struktury. W ext4 stosuje się m.in. ekstenty, opisujące ciągłe zakresy bloków.
- **Struktury wolnej przestrzeni**: np. bitmapy wolnych bloków i inode'ów; konkretny układ zależy od systemu plików.
- **Dziennik (journal)**: w systemach takich jak ext4 umożliwia odzyskanie spójności po awarii; nie jest kopią zapasową.

### Dowiązania i usuwanie plików

```bash
printf 'abc\n' > a.txt
ln a.txt b.txt       # hard link
ln -s a.txt c.txt    # symbolic link
ls -li
stat a.txt
rm a.txt
cat b.txt            # nadal działa
cat c.txt            # link wiszący, cel usunięty
```

Hard link jest kolejną nazwą tego samego inode. Nie można zwykle tworzyć takich linków przez granice systemów plików ani do katalogów. Symlink ma własny inode i zawiera ścieżkę celu; może wskazywać nieistniejący obiekt. `unlink()` usuwa wpis katalogowy. Dane mogą pozostawać dostępne przez otwarte deskryptory aż do zamknięcia ostatniego uchwytu, nawet gdy liczba dowiązań spadnie do zera.

### VFS, montowanie i deskryptory

VFS zapewnia wspólne operacje (`open`, `read`, `write`, `close`) nad różnymi implementacjami, np. ext4, XFS, tmpfs, NFS. Deskryptor jest małą liczbą całkowitą w tablicy procesu, wskazującą na otwarty opis pliku; ten zawiera m.in. bieżącą pozycję. Deskryptory 0, 1 i 2 to zwykle stdin, stdout i stderr.

```bash
lsblk -f             # urządzenia i typy systemów plików
findmnt              # montowania
df -h                # wolna przestrzeń
df -i                # dostępność inode'ów
du -sh katalog       # rozmiar zajęty przez drzewo
```

### Dopytania i pułapki

**Jak może być pełny dysk mimo dostępnych GB?** Wyczerpała się pula inode'ów albo zadziałała quota. `df -i` pomaga w diagnozie. Nie wszystkie systemy plików mają stałą pulę inode'ów.

**Czy plik to zawsze dane na dysku?** Nie. W UNIX występują m.in. urządzenia, FIFO, sockety i wirtualne pliki `/proc`. Hasło „wszystko jest plikiem” opisuje wspólny interfejs, nie dosłowną identyczność wszystkich zasobów.

**Co oznaczają r/w/x dla katalogu?** `r` – lista nazw, `w` – modyfikacja wpisów, `x` – przeszukiwanie/przechodzenie przez katalog. Do usunięcia pliku zasadniczo potrzeba `w+x` na katalogu nadrzędnym, nie `w` na samym pliku (dodatkowe ograniczenia, np. sticky bit, mogą zmienić wynik).

---

## 3. Co to są listy kontroli dostępu (Access Control List, ACL)? Jaki jest cel ich stosowania?

### Odpowiedź na egzamin

ACL to struktury określające, jakie operacje na obiekcie mogą wykonywać konkretne podmioty. W uniksowych systemach plików rozszerzają klasyczne prawa `rwx` właściciela, grupy i pozostałych użytkowników o reguły dla nazwanych użytkowników i grup. Pozwalają precyzyjnie udostępnić zasób bez zmiany jego właściciela lub tworzenia oddzielnej grupy dla każdej kombinacji uprawnień.

### Klasyczne uprawnienia a POSIX ACL w Linuxie

`chmod 640 plik` oznacza `rw- r-- ---`. Załóżmy, że użytkownik Bartek ma mieć odczyt, choć nie należy do grupy właściciela. ACL pozwala nadać mu prawo indywidualnie:

```bash
setfacl -m u:bartek:r-- raport.txt
getfacl raport.txt
setfacl -x u:bartek raport.txt
```

Przykładowa lista:

```text
user::rw-
user:bartek:rw-      #effective:r--
group::r--
mask::r--
other::---
```

`mask` ogranicza skuteczne prawa nazwanych użytkowników, nazwanych grup i grupy właściciela; nie ogranicza właściciela ani `other`. W powyższym przykładzie Bartek ma wpis `rw-`, ale efektywnie tylko `r--`.

Sprawdzanie praw w uproszczeniu: najpierw właściciel; potem pasujący nazwany użytkownik z maską; potem pasujące grupy (ich uprawnienia są łączone i ograniczane maską); w przeciwnym razie `other`. Nie wybiera się po prostu najkorzystniejszej z wszystkich kategorii. Dodatkowe mechanizmy bezpieczeństwa, np. SELinux, mogą odmówić dostępu mimo zezwolenia ACL.

### Default ACL

```bash
setfacl -m d:u:bartek:rwx wspolny_katalog
getfacl wspolny_katalog
```

Domyślna ACL katalogu stanowi wzorzec ACL dla nowo tworzonych obiektów. Ostateczne prawa są również ograniczone przez tryb żądany podczas tworzenia. Nie zmienia wstecz praw już istniejących plików. ACL dostępu i domyślna ACL to różne rzeczy.

### Dopytania komisji

**Co oznacza `+` w `ls -l`?** Zwykle dodatkową informację o prawach, np. rozszerzoną ACL; szczegóły odczytamy `getfacl`.

**Czy `chmod` może zmienić efektywne prawa ACL?** Tak. Bity grupowe w trybie obiektu z rozszerzoną ACL odpowiadają masce, więc zmiana grupowych praw przez `chmod` może wpłynąć na inne wpisy.

**Pułapka:** POSIX ACL nie jest identyczne z Windows ACL, NFSv4 ACL lub ACL na routerach. Te mechanizmy mają wspólną ideę, ale inne reguły i semantykę.

---

## 4. Opisz działanie systemu kontyngentów (quota) w dyskowych systemach plików.

### Odpowiedź na egzamin

Quota jest mechanizmem rozliczania i ograniczania wykorzystania systemu plików przez użytkowników, grupy lub projekty. Limity mogą dotyczyć zajętej przestrzeni (bloków) oraz liczby inode'ów. Limit twardy (`hard limit`) nie pozwala przekroczyć wskazanej wartości zwykłymi operacjami przy włączonym egzekwowaniu. Limit miękki (`soft limit`) można czasowo przekroczyć w okresie karencji (`grace period`); po jego upływie dalsza alokacja jest blokowana, dopóki użytkownik nie zejdzie poniżej limitu. Mechanizm chroni zasoby współdzielone przed zajęciem przez jednego użytkownika.

### Przykład

Użytkownik ma soft limit 5 GB, hard limit 6 GB, karencję 7 dni. Po przekroczeniu 5 GB zaczyna się odliczanie. W karencji może zwiększyć zużycie do 6 GB, ale po 7 dniach, jeśli nadal jest ponad 5 GB, dalsza alokacja będzie odrzucana. Usuwanie plików wciąż jest możliwe. Drugi limit, np. 20 000 inode'ów, zabezpiecza przed tworzeniem milionów pustych plików.

### Konfiguracja (przykładowe narzędzia)

W tradycyjnym modelu Linux administrator włącza obsługę quota dla montowanego systemu plików (np. opcje `usrquota`, `grpquota`), inicjalizuje struktury rozliczeń, włącza egzekwowanie i ustala limity. Szczegóły zależą od systemu plików (ext4 i XFS różnią się obsługą i narzędziami), więc poniższe polecenia pokazują role, a nie uniwersalną instrukcję wdrożeniową:

```bash
quota -s                     # własne zużycie i limity
sudo repquota -a             # raport dla systemów plików z quota
sudo edquota -u ala          # edycja limitów użytkownika
sudo edquota -t              # ustawienia karencji w tradycyjnym quota
```

W XFS stosuje się również `xfs_quota`. Przy zapisie jądro rozlicza alokację na podstawie właściciela, grupy lub projektu i może zwrócić `EDQUOT`. `ENOSPC` oznacza brak przestrzeni/zasobów na poziomie systemu plików. Oba błędy są różne.

### Dopytania i ciekawostki

**Czy quota jest tym samym co partycja o rozmiarze 5 GB?** Nie. Quota nakłada limit logiczny na podmiot, a partycja ogranicza cały przydzielony obszar. Wiele kont może współdzielić ten sam system plików.

**Czy soft limit to tylko ostrzeżenie?** Nie. Po karencji staje się skuteczną barierą dalszej alokacji, jeśli zużycie nadal przekracza próg.

**Czy rozmiar z `ls -l` zawsze odpowiada zajętym blokom?** Nie, np. pliki rzadkie (sparse files) mają logiczny rozmiar większy niż liczba zaalokowanych bloków. Dlatego warto rozróżniać `du` od `du --apparent-size`.

---

## 5. Na czym polega zmiana kontekstu pracy uniksowego systemu operacyjnego? Czym różni się od zmiany trybu?

### Odpowiedź na egzamin

Zmiana kontekstu (context switch) polega na zatrzymaniu wykonywania jednego procesu lub wątku, zapisaniu jego stanu wykonania i odtworzeniu stanu innego zadania, aby procesor mógł je kontynuować. Stan obejmuje m.in. licznik rozkazów, wskaźnik stosu, rejestry i flagi procesora; przy przełączeniu przestrzeni adresowej zmienia się także odpowiedni kontekst zarządzania pamięcią. Zmiana trybu (mode switch) to przejście między trybem użytkownika i trybem jądra, np. podczas wywołania systemowego. Nie musi oznaczać zmiany aktualnego zadania. To dwie odrębne operacje.

### Przykład przebiegu

```text
A (user) -> syscall getpid() -> A (kernel) -> A (user)
           zmiana trybu           zmiana trybu
           brak przełączenia zadania w typowym przypadku

A (user) -> syscall read() -> A (kernel, czeka na dane)
                            -> scheduler -> B (kernel) -> B (user)
                               zmiana kontekstu
```

Wątek może dobrowolnie oddać CPU, np. czekając na I/O, lub zostać wywłaszczony (preemption), np. po przerwaniu zegarowym albo gdy pojawi się zadanie, które według planisty powinno wykonać się wcześniej.

Jądro utrzymuje struktury opisujące zadania (w Linuksie m.in. `task_struct` i stos jądra). Scheduler wybiera zadanie gotowe do pracy. Przełączenie może obejmować odtworzenie rejestrów i aktualizację mapowania pamięci. Przełączenie wątków tego samego procesu często nie wymaga zmiany przestrzeni adresowej, choć nadal wymaga zmiany stanu wykonania.

### Dlaczego operacja kosztuje?

Bezpośredni koszt to zapis/odtworzenie stanu i praca planisty. Koszty pośrednie to gorsza lokalność cache i TLB; nie wszystkie cache są automatycznie czyszczone, a mechanizmy typu ASID/PCID mogą ograniczać koszty TLB. Zbyt częste przełączanie może zmniejszać przepustowość obliczeń.

### Dopytania komisji

**Czy każdy syscall zmienia kontekst?** Nie. `getpid()` zwykle wraca do tego samego zadania. Blokujący `read()` może doprowadzić do przełączenia, jeśli musi czekać. Niektóre operacje biblioteczne korzystają z vDSO i nawet nie wymagają wejścia do jądra.

**Czy przerwanie sprzętowe zawsze oznacza przełączenie procesu?** Nie. Jądro może obsłużyć przerwanie i kontynuować to samo zadanie.

**Po co tryb jądra?** Kod użytkownika nie może swobodnie wykonywać uprzywilejowanych instrukcji, np. zmieniać tablic stron czy bezpośrednio zarządzać urządzeniami. Kontrolowany mechanizm system calls chroni system.

---

## 6. Co to jest priorytet procesu w systemach uniksowych? Jak jest wyznaczany i do czego służy?

### Odpowiedź na egzamin

Priorytet jest parametrem wykorzystywanym przez planistę przy przydzielaniu czasu procesora zadaniom gotowym do wykonania. Sposób wyznaczania zależy od polityki szeregowania. W typowej klasie zadań zwykłych systemu Linux na ich względny udział w CPU wpływa wartość `nice` od -20 do 19: niższa liczba oznacza większą wagę. W klasach czasu rzeczywistego, np. `SCHED_FIFO` i `SCHED_RR`, stosuje się odrębne priorytety statyczne. Scheduler uwzględnia również stan zadania, politykę, ograniczenia grup zasobów i mechanizmy sprawiedliwości.

### Praktyka

```bash
nice -n 10 ./program          # niższa względna preferencja CPU
renice -n 5 -p 1234            # ustawienie nice dla PID
ps -eo pid,ni,pri,cls,comm
chrt -p 1234                   # polityka i priorytet zadania
```

Zwiększanie preferencji przez obniżenie nice zwykle wymaga odpowiednich uprawnień lub skonfigurowanego limitu. W Linuksie nice dotyczy wątku, choć w potocznym użyciu mówi się o priorytecie procesu.

| Polityka Linux | Charakterystyka |
|---|---|
| `SCHED_OTHER` | Zwykłe zadania, rozdział CPU zależny m.in. od nice |
| `SCHED_FIFO` | Zadanie RT o wyższym priorytecie wygrywa; przy tym samym priorytecie brak typowego kwantu RR |
| `SCHED_RR` | Jak FIFO, ale z kwantem dla zadań na tym samym poziomie |
| `SCHED_DEADLINE` | Planowanie według parametrów czasu wykonania, terminu i okresu |

Linux stosował CFS jako główną politykę fair scheduling; nowsze implementacje wykorzystują EEVDF. Nie należy utożsamiać `nice` z bezwzględnym pierwszeństwem ani z konkretną liczbą milisekund. Jeśli tylko jeden zwykły proces jest gotowy i nie ograniczono go inaczej, może wykorzystać całe dostępne CPU niezależnie od nice.

### Dopytania

**Czym jest zagłodzenie (starvation)?** Zadanie pozostaje gotowe, lecz długo nie uzyskuje CPU, bo inne wygrywają. Może temu przeciwdziałać np. mechanizm aging albo sprawiedliwy podział czasu w zwykłych klasach.

**Co to inwersja priorytetów?** Wysokopriorytetowe zadanie czeka na blokadę trzymaną przez niskopriorytetowe, które może być wypierane przez średniopriorytetowe. Priority inheritance czasowo podnosi priorytet właściciela blokady w odpowiednich mechanizmach synchronizacji.

**Pułapka:** priorytet CPU nie jest bezpośrednio priorytetem I/O; osobne mechanizmy mogą kontrolować dostęp do innych zasobów.

---

## 7. Opisz mechanizm komunikacji między procesami w systemach uniksowych polegający na przesyłaniu sygnałów.

### Odpowiedź na egzamin

Sygnały są asynchronicznym mechanizmem informowania procesów lub wątków o zdarzeniach. Mogą pochodzić od jądra, terminala, samego procesu lub innego uprawnionego procesu. Po wygenerowaniu sygnał może oczekiwać na dostarczenie, jeśli jest blokowany. Proces może mieć domyślną akcję, ignorować sygnał albo obsługiwać go własną funkcją. Wyjątki to `SIGKILL` i `SIGSTOP`, których nie można przechwycić, zignorować ani zablokować. Sygnały służą głównie do powiadamiania i sterowania, a nie przesyłania dużych danych.

| Sygnał | Typowe znaczenie |
|---|---|
| `SIGTERM` | Prośba o zakończenie, możliwość posprzątania zasobów |
| `SIGKILL` | Wymuszone zakończenie bez handlera |
| `SIGINT` | Przerwanie, często Ctrl+C |
| `SIGSTOP` / `SIGCONT` | Zatrzymanie / wznowienie |
| `SIGSEGV` | Naruszenie ochrony pamięci, domyślnie zakończenie |
| `SIGCHLD` | Zmiana stanu procesu potomnego |
| `SIGHUP` | Historycznie rozłączenie terminala; wiele demonów interpretuje jako reload |
| `SIGUSR1`, `SIGUSR2` | Znaczenie określane przez aplikację |

```bash
kill -TERM 1234
kill -STOP 1234
kill -CONT 1234
kill -l
```

`kill()` wysyła sygnał, niekoniecznie zabija. Można wysyłać sygnały do grup procesów; uprawnienia nadawcy są kontrolowane przez jądro.

### Bezpieczny handler w C (POSIX)

```c
#include <signal.h>
#include <stdio.h>
#include <unistd.h>

static volatile sig_atomic_t stop = 0;

static void handler(int sig) {
    (void)sig;
    stop = 1;
}

int main(void) {
    struct sigaction sa = {0};
    sa.sa_handler = handler;
    sigemptyset(&sa.sa_mask);
    if (sigaction(SIGTERM, &sa, NULL) == -1) return 1;
    while (!stop) sleep(1);
    puts("Koncze bezpiecznie");
    return 0;
}
```

Handler powinien wykonywać tylko operacje dozwolone w kontekście sygnałowym (async-signal-safe). `printf()` i `malloc()` nie są ogólnie bezpieczne wewnątrz handlera. Flaga `sig_atomic_t` pozwala w tym prostym jednowątkowym przykładzie odroczyć pracę do zwykłego kodu.

### Generowanie, oczekiwanie i dostarczanie

Maska sygnałów może blokować dostarczenie. Sygnał wtedy oczekuje (pending). Standardowe sygnały tego samego typu mogą się zlewać: trzy wystąpienia nie muszą oznaczać trzech wywołań handlera. Sygnały czasu rzeczywistego mogą być kolejkowane i przenosić niewielką wartość przez `sigqueue()`. W programie wielowątkowym trzeba rozróżniać sygnały skierowane do procesu i konkretnego wątku; maski są per wątek.

### Dopytania

**Dlaczego nie używać od razu `kill -9`?** Proces nie może wtedy wykonać procedury porządkowej, zapisać stanu ani samodzielnie domknąć transakcji. Najpierw zwykle `SIGTERM`.

**Czy sygnał zastępuje pipe albo socket?** Nie. Do przesyłania strumieni danych lepsze są potoki, gniazda lub pamięć współdzielona; sygnał służy przede wszystkim do powiadomienia.

---

## 8. Opisz zastosowanie protokołu LDAP.

### Odpowiedź na egzamin

LDAP (Lightweight Directory Access Protocol) to protokół dostępu do usług katalogowych. Pozwala wyszukiwać, odczytywać oraz, przy odpowiednich uprawnieniach, modyfikować wpisy opisujące użytkowników, grupy, urządzenia i inne obiekty organizacji. Dane mają zwykle hierarchiczną strukturę DIT (Directory Information Tree). Wpisy posiadają atrybuty, klasy obiektów i jednoznaczną nazwę DN. LDAP jest powszechnie używany do centralizacji tożsamości, katalogów pracowników, członkostwa w grupach i integracji logowania.

### Przykładowe drzewo

```text
dc=example,dc=org
├── ou=People
│   ├── uid=ala
│   └── uid=bartek
└── ou=Groups
    └── cn=developers
```

DN Ali: `uid=ala,ou=People,dc=example,dc=org`. RDN to względna nazwa wpisu, np. `uid=ala`. Atrybuty mogą zawierać `cn`, `mail`, `uidNumber`, `gidNumber`. `objectClass` określa m.in. wymagane i dozwolone atrybuty zgodnie ze schematem.

Typowe operacje LDAP: `Bind` (ustanowienie stanu uwierzytelnienia), `Search`, `Compare`, `Add`, `Modify`, `Delete`, `Modify DN`, `Unbind`. Wyszukiwanie ma bazę, zakres (base/one/subtree) oraz filtr.

```bash
ldapsearch -x -H ldap://ldap.example.org -ZZ \
  -b 'ou=People,dc=example,dc=org' '(uid=ala)' cn mail
```

Przykład wymaga działającego serwera, certyfikatu i odpowiednich praw. `-ZZ` wymaga udanego StartTLS. Porty konwencjonalne to TCP 389 dla LDAP (możliwy StartTLS) i TCP 636 dla LDAP przez TLS (LDAPS). Nie należy wysyłać haseł przez nieszyfrowany simple bind.

### LDAP a baza relacyjna

LDAP opisuje hierarchiczny katalog i jest typowo zoptymalizowany pod wyszukiwanie danych tożsamości. SQL modeluje relacje i oferuje ogólne zapytania, złączenia oraz transakcje. LDAP jest protokołem, nie konkretną bazą ani produktem. OpenLDAP i Microsoft Active Directory to przykłady usług obsługujących LDAP.

### Dopytania

**Czy LDAP służy do logowania?** Może uczestniczyć w uwierzytelnianiu przez Bind albo dostarczać informacje potrzebne do autoryzacji. Nie jest wyłącznie protokołem logowania.

**Co to NSS i SSSD?** NSS pozwala systemowi odnajdywać dane kont i grup; SSSD może dostarczać te dane i usługi uwierzytelniania korzystające z centralnego katalogu. PAM realizuje politykę dostępu aplikacji.

**Ciekawostka:** w LDAP filtr `(&(objectClass=person)(uid=ala))` łączy warunki operatorem AND. Dane w filtrach z wejścia użytkownika należy właściwie escapować, podobnie jak w innych językach zapytań.

---

## 9. Jakie jest zastosowanie protokołu Kerberos?

### Odpowiedź na egzamin

Kerberos to sieciowy protokół uwierzytelniania oparty na zaufanym centrum dystrybucji kluczy (KDC) i czasowych biletach. Umożliwia klientowi oraz usłudze potwierdzenie tożsamości bez przesyłania hasła do każdej usługi. Użytkownik uzyskuje najpierw Ticket Granting Ticket (TGT), a następnie na jego podstawie bilety do konkretnych usług. Mechanizm umożliwia Single Sign-On w środowisku rozproszonym, np. domenach Active Directory, i może zapewniać wzajemne uwierzytelnienie klienta i serwera.

### Przebieg protokołu

```mermaid
sequenceDiagram
    participant C as Klient
    participant AS as Authentication Server
    participant TGS as Ticket Granting Server
    participant S as Usługa
    C->>AS: AS-REQ (zwykle preauthentication)
    AS-->>C: AS-REP (TGT + klucz sesji klient–TGS)
    C->>TGS: TGS-REQ (TGT, authenticator, nazwa usługi)
    TGS-->>C: TGS-REP (bilet usługi + klucz sesji)
    C->>S: AP-REQ (bilet usługi + authenticator)
    S-->>C: AP-REP (opcjonalne wzajemne uwierzytelnienie)
```

1. AS weryfikuje klienta (np. preauthentication z kluczem wyprowadzonym z hasła). TGT jest zaszyfrowany kluczem TGS, a klient otrzymuje osobno klucz sesji w chronionej części odpowiedzi.
2. TGS odczytuje TGT i sprawdza authenticator. Wystawia bilet dla wybranej usługi, zaszyfrowany długoterminowym kluczem tej usługi.
3. Klient przedstawia bilet usłudze i dowodzi posiadania klucza sesyjnego, przesyłając authenticator. Serwer odczytuje bilet i może potwierdzić swoją tożsamość w odpowiedzi.

AS i TGS to logiczne role KDC. Bilety mają okres ważności, a znaczniki czasu i mechanizmy wykrywania powtórzeń pomagają ograniczać replay. Wymaga to synchronizacji zegarów (np. NTP) i zaufania do KDC. Przykładowy principal: `ala@EXAMPLE.ORG`, principal usługi: `HTTP/www.example.org@EXAMPLE.ORG`.

```bash
kinit ala@EXAMPLE.ORG    # uzyskanie poświadczeń
klist                    # podgląd biletów
kvno HTTP/www.example.org@EXAMPLE.ORG
kdestroy                 # usunięcie lokalnych poświadczeń
```

### LDAP vs Kerberos vs PAM

| Mechanizm | Główna rola | Pytanie, na które odpowiada |
|---|---|---|
| LDAP | Dostęp do katalogu | Jakie dane i grupy ma użytkownik? |
| Kerberos | Uwierzytelnianie sieciowe | Jak dowieść tożsamości wobec usługi? |
| PAM | Modularna polityka aplikacji | Jak system ma sprawdzić i obsłużyć dostęp? |
| ACL | Kontrola dostępu do zasobu | Co użytkownik może zrobić z obiektem? |

### Dopytania komisji

**Czy użytkownik otrzymuje klucz prywatny usługi?** Nie. Dostaje bilet zaszyfrowany kluczem usługi oraz odpowiedni klucz sesji. Klucza długoterminowego usługi nie musi znać.

**Czy Kerberos zapewnia autoryzację?** Przede wszystkim uwierzytelnianie; aplikacja podejmuje decyzję o uprawnieniach. Rozszerzenia, np. PAC w AD, mogą przenosić dane autoryzacyjne.

**Czy Kerberos szyfruje automatycznie cały ruch aplikacji?** Nie. Może zapewniać materiał do ochrony komunikacji, ale użycie ochrony danych zależy od protokołu/aplikacji.

**Co w przypadku awarii KDC?** Nowe bilety mogą być niedostępne; już uzyskane bilety mogą nadal działać do czasu wygaśnięcia, zależnie od usługi i infrastruktury.

---

## Powtórka przekrojowa

Spróbuj bez notatek: wyjaśnij różnicę między PAM, NSS, LDAP i Kerberosem; narysuj inode i dwa hard linki; oblicz efektywne prawo ACL przy masce `r--`; odróżnij przekroczenie soft quota od hard quota; opowiedz, co robi CPU po blokującym `read()`; porównaj `SIGTERM` i `SIGKILL`.

## Źródła do pogłębienia

- [Linux-PAM: pam.conf(5)](https://man7.org/linux/man-pages/man5/pam.conf.5.html)
- Lokalne podręczniki: `man 5 acl`, `man 7 inode`, `man 7 signal`, `man 7 sched`, `man 1 quota`, `man 2 open`.
- [RFC 4511 — LDAP](https://www.rfc-editor.org/rfc/rfc4511)
- [RFC 4120 — Kerberos V5](https://www.rfc-editor.org/rfc/rfc4120)
- [MIT Kerberos documentation](https://web.mit.edu/kerberos/krb5-latest/doc/)
