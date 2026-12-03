# Algorytmy i struktury danych

Pytania 29–36 | semestr 2 | wspólne dla wszystkich ścieżek

Źródło pytań: `pytania_na_egzamin_dyplomowy_inzynierski.pdf`, s. 1. Opracowanie dydaktyczne, nie oficjalny klucz. Złożoności podajemy w typowym modelu RAM ze stałokosztowymi operacjami na kluczach/liczbach o odpowiednio ograniczonej długości. V oznacza liczbę wierzchołków, E liczbę krawędzi.

## Spis pytań

29. Sortowania o złożonościach O(n²), O(n log n), O(n)
30. Algorytmy zachłanne
31. Najkrótsze ścieżki między wszystkimi parami
32. Techniki projektowania algorytmów
33. Porównanie Θ(n³) i Θ(n²)
34. Macierzowa i listowa reprezentacja grafów
35. Maksymalny przepływ
36. Programowanie dynamiczne

---

## 29. Przedstaw po jednym przykładzie algorytmów sortujących o złożoności czasowej O(n²), O(n log n) oraz O(n) i wyjaśnij, kiedy każdy z nich jest dobrym wyborem.

### Odpowiedź na egzamin

Przykładami są insertion sort (sortowanie przez wstawianie), mergesort (sortowanie przez scalanie) i counting sort (sortowanie przez zliczanie). Insertion sort ma najgorszą złożoność Θ(n²), ale dla danych prawie posortowanych może działać bardzo szybko, a dla już posortowanych liniowo. Mergesort gwarantuje Θ(n log n) i jest stabilny przy standardowej implementacji, dlatego nadaje się do dużych danych i sytuacji wymagających zachowania kolejności równych kluczy. Counting sort nie porównuje par elementów, lecz zlicza wystąpienia kluczy. Ma koszt Θ(n+k), gdzie k to liczba możliwych wartości w rozpatrywanym przedziale. Jest liniowy względem n przy k=O(n); jest dobry dla ograniczonego zakresu kluczy całkowitych.

| Algorytm | Najlepszy przypadek | Najgorszy przypadek | Pamięć dodatkowa | Stabilność standardowej wersji |
|---|---|---|---|---|
| Insertion sort | Θ(n) | Θ(n²) | Θ(1) | Tak |
| Mergesort (tablice) | Θ(n log n) | Θ(n log n) | Θ(n) | Tak |
| Counting sort (stabilny) | Θ(n+k) | Θ(n+k) | Θ(n+k) | Tak |
| Heapsort | Zależnie od danych/implementacji | Θ(n log n) | Θ(1) | Nie |
| Quicksort | Θ(n log n) | Θ(n²) | Zależnie od stosu | Zwykle nie |

### A. Insertion sort

Utrzymujemy posortowany prefiks. Kolejny element wstawiamy na właściwe miejsce, przesuwając większe elementy w prawo.

```python
def insertion_sort(a):
    for i in range(1, len(a)):
        x = a[i]
        j = i - 1
        while j >= 0 and a[j] > x:
            a[j + 1] = a[j]
            j -= 1
        a[j + 1] = x
    return a
```

```text
[5, 2, 4, 1]
[2, 5, 4, 1]
[2, 4, 5, 1]
[1, 2, 4, 5]
```

Najgorsze wejście (odwrotna kolejność, różne klucze): 1+2+...+(n-1)=n(n-1)/2 przesunięć. Przy już posortowanej tablicy pętla wewnętrzna nie przesuwa elementów. Dokładniej koszt wynosi Θ(n+I), gdzie I jest liczbą inwersji, czyli par indeksów i<j, dla których a[i]>a[j].

**Niezmiennik:** przed iteracją i prefiks a[0:i] jest posortowany i zawiera te same elementy co pierwotny prefiks. Wstawienie zachowuje tę własność dla i+1. Na końcu cały zbiór jest posortowany.

**Kiedy dobry?** Małe tablice, dane prawie posortowane, końcowe fazy algorytmów hybrydowych. Jest stabilny, bo przesuwa wyłącznie elementy ściśle większe.

### B. Mergesort

Dzielimy tablicę na połowy, rekurencyjnie sortujemy każdą i scalamy dwie posortowane sekwencje w czasie liniowym.

```python
def merge_sort(a):
    if len(a) <= 1:
        return a[:]
    m = len(a) // 2
    l, r = merge_sort(a[:m]), merge_sort(a[m:])
    i = j = 0
    out = []
    while i < len(l) and j < len(r):
        if l[i] <= r[j]:  # lewa strona przy remisie = stabilność
            out.append(l[i]); i += 1
        else:
            out.append(r[j]); j += 1
    out.extend(l[i:]); out.extend(r[j:])
    return out
```

```text
          [5, 2, 4, 1]
          /          \
       [5, 2]       [4, 1]
       /   \        /   \
      [5] [2]      [4] [1]
       \   /        \   /
       [2, 5]       [1, 4]
          \          /
          [1, 2, 4, 5]
```

Równanie rekurencyjne T(n)=2T(n/2)+Θ(n) dla potęg dwójki, z T(1)=Θ(1). Jest log₂ n poziomów scalania, na każdym łączna praca Θ(n). Zatem Θ(n log n). Standardowy wariant tablicowy wymaga Θ(n) pamięci pomocniczej; stos Θ(log n) mieści się w tym ograniczeniu. Można scalać listy wiązane przez przepinanie wskaźników z mniejszym buforem danych.

**Kiedy dobry?** Stabilne sortowanie rekordów, listy wiązane, sortowanie zewnętrzne (duże pliki, ograniczony RAM) z sekwencyjnymi odczytami i zapisami. Jeżeli klucz to data, stabilność pozwala zachować wcześniejsze uporządkowanie np. po nazwisku dla rekordów z tą samą datą.

### C. Counting sort

Zakładamy całkowite klucze 0…k-1. Zliczamy wystąpienia, obliczamy sumy prefiksowe i umieszczamy elementy w tablicy wynikowej. Dla kluczy w przedziale [a,b] stosujemy przesunięcie o a, k=b-a+1.

```python
def counting_sort(a, k):
    # Warunek wstępny: każdy klucz należy do [0, k).
    count = [0] * k
    for x in a:
        count[x] += 1
    for i in range(1, k):
        count[i] += count[i - 1]
    out = [None] * len(a)
    for x in reversed(a):
        count[x] -= 1
        out[count[x]] = x
    return out
```

Dla `[3,1,2,1,0]`, k=4:

| Klucz | 0 | 1 | 2 | 3 |
|---|---:|---:|---:|---:|
| Liczności | 1 | 2 | 1 | 1 |
| Sumy prefiksowe | 1 | 3 | 4 | 5 |

Wynik `[0,1,1,2,3]`. Przechodzenie od końca zachowuje stabilność przy sortowaniu rekordów według klucza. Dla samych liczb można po prostu wypisać każdy klucz odpowiednią liczbę razy; wtedy bufor pomocniczy ma Θ(k).

**Kiedy dobry?** Oceny 1–5, miesiące 1–12, wartości 8-bitowe 0–255. Nie jest dobrym wyborem dla n=1000 i zakresu 0…10^12, bo tablica zliczeń byłaby ogromna.

### Dlaczego nie można zawsze sortować liniowo?

W modelu sortowania wyłącznie przez porównania, dla n różnych kluczy istnieje n! możliwych porządków. Drzewo decyzji porównań ma co najmniej n! liści, więc jego wysokość jest co najmniej log₂(n!) = Ω(n log n) (np. ze wzoru Stirlinga). Jest to dolne ograniczenie najgorszego przypadku w tym modelu. Counting sort omija je przez wykorzystanie wartości kluczy jako indeksów. Radix sort wykorzystuje kolejne cyfry, zwykle ze stabilnym sortowaniem każdego poziomu; koszt Θ(d(n+k)), gdzie d to liczba cyfr, k podstawa.

### Dopytania komisji

**Czym jest stabilność?** Zachowanie względnej kolejności rekordów o równych kluczach. Nie oznacza braku awarii ani gwarancji czasu.

**Czy quicksort jest Θ(n log n)?** W typowej wersji z losowym pivotem czas oczekiwany Θ(n log n), najgorszy Θ(n²). Jego dobra lokalność pamięci i niewielkie narzuty są powodem popularności.

**Czy O(n) oznacza, że każdy counting sort jest liniowy?** Nie. Trzeba podać parametr k i założenie o zakresie.

---

## 30. Wyjaśnij, czym są algorytmy zachłanne.

### Odpowiedź na egzamin

Algorytm zachłanny (greedy) konstruuje rozwiązanie przez wybieranie na każdym kroku lokalnie najlepszej dostępnej decyzji według określonego kryterium, zwykle bez cofania wcześniejszych wyborów. Może dać globalnie optymalne rozwiązanie, jeśli problem posiada własność zachłannego wyboru i optymalną podstrukturę. Dla innych problemów metoda zachłanna jest tylko heurystyką lub daje przybliżenie. Przykłady optymalnych algorytmów zachłannych to Kruskal i Prim dla minimalnego drzewa rozpinającego, Dijkstra przy nieujemnych wagach, kodowanie Huffmana i wybór maksymalnej liczby niekolidujących przedziałów według najwcześniejszego końca.

### Przykład: planowanie zajęć

Zadanie: wybrać jak najwięcej niekolidujących zajęć z przedziałami półotwartymi `[start, end)`.

| Zajęcia | Początek | Koniec |
|---|---:|---:|
| A | 0 | 3 |
| B | 1 | 2 |
| C | 2 | 4 |
| D | 3 | 5 |
| E | 4 | 6 |

Sortujemy po końcu: B, A, C, D, E. Wybieramy B, odrzucamy A, wybieramy C, odrzucamy D, wybieramy E. Otrzymujemy trzy zajęcia.

```python
def schedule(intervals):
    chosen = []
    end = float('-inf')
    for a, b in sorted(intervals, key=lambda x: x[1]):
        if a >= end:
            chosen.append((a, b))
            end = b
    return chosen
```

Koszt O(n log n) sortowania i O(n) skanowania. Dla danych już posortowanych O(n).

### Dlaczego to działa? Argument wymiany

Niech G będzie przedziałem kończącym się najwcześniej. Weźmy rozwiązanie optymalne, którego pierwszy wybrany przedział to O. Ponieważ koniec G nie jest późniejszy niż koniec O, możemy zastąpić O przez G bez utraty możliwości wykonania pozostałych zajęć. Istnieje więc rozwiązanie optymalne zaczynające się od zachłannego wyboru G. Po tym wyborze zostaje problem o tej samej strukturze, ale na późniejszych przedziałach. Indukcyjnie algorytm jest optymalny.

### Kontrprzykład: wydawanie reszty

Monety 1, 3, 4; kwota 6. Wybieranie największej możliwej monety daje 4+1+1 (3 monety). Optimum to 3+3 (2 monety). Lokalnie najlepsza decyzja nie musi należeć do rozwiązania globalnie najlepszego.

Analogicznie dla problemu plecakowego 0/1 pojemność 50, przedmioty `(waga, wartość)`: (10,60), (20,100), (30,120). Wybór według wartości na jednostkę wagi daje 160, a optimum 220. Dla plecaka ułamkowego można brać część przedmiotu i zachłanna kolejność według stosunku wartości do wagi jest optymalna (tu 240).

### Dopytania komisji

**Czym greedy różni się od dynamic programming?** Greedy zatwierdza pojedynczy lokalny wybór, DP porównuje konsekwencje różnych przejść między stanami. DP wymaga odpowiedniej dekompozycji problemu, niekoniecznie własności zachłannego wyboru.

**Czy algorytm zachłanny zawsze jest szybszy?** Nie, ale często jest prostszy i wymaga mniej stanów. Złożoność zależy od struktur danych i konkretnego problemu.

**Jak dowieść poprawności?** Argument wymiany, dowód „greedy stays ahead” lub własność przekroju (MST). Sam fakt, że rozwiązanie wygląda dobrze na kilku przykładach, nie stanowi dowodu.

---

## 31. W jaki sposób znaleźć najkrótsze ścieżki między wszystkimi wierzchołkami w grafie ważonym?

### Odpowiedź na egzamin

Problem APSP (All-Pairs Shortest Paths) można rozwiązać algorytmem Floyda–Warshalla w czasie Θ(V³) i pamięci Θ(V²). Algorytm wykorzystuje programowanie dynamiczne: kolejno dopuszcza każdy wierzchołek jako pośredni na ścieżce i aktualizuje odległość d[i][j] = min(d[i][j], d[i][k]+d[k][j]). Działa również dla ujemnych wag, jeśli nie ma osiągalnych cykli ujemnych wpływających na daną parę. W grafach rzadkich z nieujemnymi wagami można uruchomić Dijkstrę z każdego wierzchołka; dla grafów rzadkich z ujemnymi krawędziami, ale bez ujemnych cykli, stosuje się też algorytm Johnsona.

### Floyd–Warshall krok po kroku

Niech D^(k)[i][j] oznacza najkrótszą odległość i→j przy dopuszczeniu jako pośrednich wyłącznie wierzchołków z pierwszych k pozycji ustalonej kolejności. Ścieżka albo omija nowy wierzchołek k, albo przechodzi przez niego, więc:

$$
D^{(k)}_{ij}=\min\left(D^{(k-1)}_{ij},D^{(k-1)}_{ik}+D^{(k-1)}_{kj}\right)
$$

Inicjalizacja: d[i][i]=0, d[i][j]=waga najtańszej bezpośredniej krawędzi, a gdy jej nie ma – ∞. Ujemna pętla własna musi być zachowana jako minimum z 0 i jej wagą.

Przykład grafu skierowanego: A→B=3, A→C=10, B→C=2, C→D=4.

```mermaid
flowchart LR
    A -->|3| B
    A -->|10| C
    B -->|2| C
    C -->|4| D
```

Początkowo:

| z / do | A | B | C | D |
|---|---:|---:|---:|---:|
| A | 0 | 3 | 10 | ∞ |
| B | ∞ | 0 | 2 | ∞ |
| C | ∞ | ∞ | 0 | 4 |
| D | ∞ | ∞ | ∞ | 0 |

Po dopuszczeniu B jako pośredniego A→C skraca się do 5. Po dopuszczeniu C uzyskujemy A→D=9 i B→D=6.

| z / do | A | B | C | D |
|---|---:|---:|---:|---:|
| A | 0 | 3 | 5 | 9 |
| B | ∞ | 0 | 2 | 6 |
| C | ∞ | ∞ | 0 | 4 |
| D | ∞ | ∞ | ∞ | 0 |

```python
def floyd_warshall(n, edges):
    inf = float('inf')
    d = [[inf] * n for _ in range(n)]
    nxt = [[None] * n for _ in range(n)]
    for i in range(n):
        d[i][i] = 0
        nxt[i][i] = i
    for u, v, w in edges:
        if w < d[u][v]:
            d[u][v] = w
            nxt[u][v] = v
    for k in range(n):  # k MUSI być pętlą zewnętrzną
        for i in range(n):
            if d[i][k] == inf: continue
            for j in range(n):
                if d[k][j] == inf: continue
                if d[i][k] + d[k][j] < d[i][j]:
                    d[i][j] = d[i][k] + d[k][j]
                    nxt[i][j] = nxt[i][k]
    if any(d[i][i] < 0 for i in range(n)):
        raise ValueError('Graf zawiera cykl ujemny')
    return d, nxt

def path(u, v, nxt):
    if nxt[u][v] is None: return None
    result = [u]
    while u != v:
        u = nxt[u][v]
        result.append(u)
    return result
```

Trzy pętle po V dają O(V³) (standardowy wariant bez pomijania jest Θ(V³), również najgorszy przypadek powyższego). Pamięć macierzy odległości i następników to Θ(V²). Przechowywanie pełnych ścieżek dla wszystkich par może wymagać Θ(V³) pamięci; macierz następników jest oszczędniejsza.

### Wybór algorytmu

| Algorytm | Wagi | Koszt wszystkich par | Typowe zastosowanie |
|---|---|---|---|
| Floyd–Warshall | Dowolne, wykrywa cykle ujemne | Θ(V³) | Grafy gęste, prosta macierz |
| V × Dijkstra, kopiec binarny | Nieujemne | O(V(V+E) log V) | Grafy rzadkie |
| V × Bellman–Ford | Ujemne dozwolone | O(V²E+V²) dla zwykłej implementacji | Prosta, lecz często kosztowna alternatywa |
| Johnson, kopiec binarny | Ujemne, bez cykli ujemnych | O(VE + V(V+E) log V) | Grafy rzadkie z ujemnymi wagami |
| V × BFS | Nieważony / jednostkowe wagi | O(V(V+E)) | Minimalna liczba krawędzi |

Johnson oblicza potencjały h(v) przy użyciu Bellmana–Forda ze sztucznego źródła, następnie zmienia wagi na `w'(u,v)=w(u,v)+h(u)-h(v)`, aby były nieujemne. Suma różnic potencjałów teleskopuje się do h(s)-h(t), więc kolejność kosztów ścieżek o tych samych końcach pozostaje niezmieniona. Po Dijkstrze odtwarza się oryginalne odległości.

### Dopytania komisji

**Co oznacza d[i][i]<0?** Istnienie ujemnego cyklu w grafie (wierzchołek może mieć ujemny zamknięty spacer). Dla par, które mogą wejść do takiego cyklu i z niego dojść do celu, nie istnieje skończona minimalna długość spaceru: koszt można zmniejszać bez ograniczeń.

**Dlaczego Dijkstra nie działa ogólnie dla ujemnych wag?** Zatwierdzony wierzchołek może później otrzymać krótszą ścieżkę przez ujemną krawędź. Np. s→a=2, s→b=5, b→a=-4; prawdziwa odległość do a wynosi 1.

**Dlaczego k musi być pętlą zewnętrzną?** To kolejność etapów DP; zamiana kolejności może użyć niepełnych stanów i pominąć ścieżki wymagające wcześniejszych aktualizacji.

---

## 32. Przedstaw trzy podstawowe techniki projektowania algorytmów.

### Odpowiedź na egzamin

Trzy klasyczne techniki to dziel i zwyciężaj (divide and conquer), programowanie zachłanne (greedy) oraz programowanie dynamiczne (dynamic programming). Dziel i zwyciężaj rozbija problem na mniejsze podproblemy, rozwiązuje je i łączy wyniki. Greedy podejmuje lokalnie najlepsze decyzje i wymaga uzasadnienia ich globalnej poprawności. DP definiuje stany i zależności między nimi, obliczając wyniki podproblemów raz, często porównując wszystkie istotne wybory. Wybór techniki zależy od struktury problemu.

| Własność | Dziel i zwyciężaj | Zachłanny | DP |
|---|---|---|---|
| Główna idea | Rozbij i połącz | Lokalnie najlepszy krok | Rozwiąż stany i zapamiętaj wyniki |
| Podproblemy | Zwykle rozłączne lub mało nakładające się | Jeden problem po wyborze | Często nakładające się |
| Rozważanie alternatyw | Zależnie od algorytmu | Zwykle tylko jeden wybór na krok | Porównanie istotnych przejść |
| Przykłady | Mergesort, binary search, Karatsuba | Kruskal, Huffman | Plecak 0/1, Floyd–Warshall, LCS |
| Dowód | Indukcja i poprawność łączenia | Argument wymiany itp. | Indukcja po stanach / optymalna podstruktura |

### Dziel i zwyciężaj – przykład

Binary search porównuje klucz z elementem środkowym posortowanej tablicy, odrzuca połowę i kontynuuje w pozostałej części. Niekiedy klasyfikuje się go dokładniej jako decrease and conquer, bo rozwiązuje tylko jeden mniejszy podproblem. Mergesort jest bezspornym przykładem divide and conquer, bo rozwiązuje dwie połowy i scala.

T(n)=2T(n/2)+Θ(n) dla mergesorta daje Θ(n log n). Dla klasycznego wyszukiwania binarnego T(n)=T(n/2)+Θ(1), czyli Θ(log n).

### Inne techniki warte znajomości

- Brute force: sprawdzenie wszystkich kandydatów; prostota kosztem potencjalnej eksplozji.
- Backtracking: konstruowanie kandydatów i odcinanie gałęzi, które nie mogą dać rozwiązania (np. N królowych).
- Branch and bound: odcinanie gałęzi na podstawie ograniczeń wartości celu; typowe dla optymalizacji kombinatorycznej.
- Randomizacja: użycie losowości np. przy wyborze pivota w quicksort.
- Redukcja: sprowadzenie problemu do innego, dla którego istnieje znany algorytm (np. skojarzenie dwudzielne do przepływu).

### Dopytania

**Czy każda rekurencja to dziel i zwyciężaj?** Nie. Rekurencja jest techniką zapisu/wykonania. DP z memoizacją, backtracking czy liniowa rekurencja także mogą być rekurencyjne.

**Czy DP i greedy są rozłączne?** To różne strategie, lecz problem może dopuszczać obie. Wybór przedziałów bez wag można rozwiązać greedy albo DP; po dodaniu wag prosta zachłanność według końca nie wystarcza.

**Uwaga dotycząca egzaminu:** PDF nie wskazuje dokładnie, które trzy techniki omawiano na wykładzie. Powyższa trójka jest klasycznym zestawem, a sąsiednie pytania bezpośrednio dotyczą greedy i DP. Warto znać także brute force i backtracking.

---

## 33. Czy algorytm o złożoności Θ(n³) jest zawsze wolniejszy od algorytmu o złożoności Θ(n²)?

### Odpowiedź na egzamin

Nie. Θ określa asymptotyczny rząd wzrostu, nie dokładny czas dla konkretnego wejścia. Algorytm sześcienny może mieć mniejsze stałe, lepszą lokalność pamięci lub mniejszy narzut, więc dla małych i średnich danych może być szybszy. Jednak jeśli porównujemy funkcje kosztu dla tego samego n, przypadku i modelu, to dla dostatecznie dużego n funkcja Θ(n³) musi być większa niż funkcja Θ(n²). Nie oznacza to, że każdy pojedynczy przypadek wejścia zachowuje się identycznie.

### Przykład liczbowy

Załóżmy czasy w abstrakcyjnych jednostkach:

$$
T_A(n)=n^3,\quad T_B(n)=1000n^2
$$

Punkt przecięcia dla dodatniego n: n³=1000n², czyli n=1000.

| n | A: n³ | B: 1000n² | Szybszy |
|---:|---:|---:|---|
| 10 | 1 000 | 100 000 | A, 100× |
| 100 | 1 000 000 | 10 000 000 | A, 10× |
| 1000 | 1 000 000 000 | 1 000 000 000 | remis |
| 10000 | 1 000 000 000 000 | 100 000 000 000 | B, 10× |

### Formalne uzasadnienie

Jeśli A=Θ(n³), to dla dostatecznie dużego n istnieje a>0 takie, że A(n)≥an³. Jeśli B=Θ(n²), to istnieje b>0 takie, że B(n)≤bn². Zatem A(n)/B(n)≥(a/b)n, co rośnie bez ograniczenia. Dla n>b/a (oraz odpowiednio dużego, by spełniać warunki definicji) A(n)>B(n).

### Co w praktyce wpływa na czas?

- Koszty stałe: alokacje, wywołania funkcji, przygotowanie danych.
- Lokalność pamięci: spójne tablice często przewyższają struktury z losowymi odwołaniami.
- Wektoryzacja SIMD, równoległość, predykcja skoków i cache.
- Charakter wejścia: algorytm może mieć bardzo różny koszt dla różnych danych o tym samym n.
- Model obliczeniowy: koszt operacji na dużych liczbach, I/O i przesyłania danych nie musi być stały.

### Dopytania i pułapki

**Czy O(n³) i O(n²) to klasy rozłączne?** Nie. O(n²) zawiera się w O(n³) dla n rosnącego, ale Θ(n²) i Θ(n³) są różnymi rzędami.

**Czy wystarczy benchmark jednego n, by ustalić Θ?** Nie. Może pomóc w praktycznej ocenie, ale nie dowodzi asymptotycznego rzędu. Potrzebna jest analiza algorytmu, a testy powinny obejmować zakres rozmiarów i rodzajów danych.

**Ciekawostka:** algorytmy hybrydowe wykorzystują prostsze metody dla małych podproblemów i asymptotycznie lepsze dla dużych. Przykład: sortowanie przez wstawianie jako końcowa faza szybszego sortowania.

---

## 34. Kiedy rozsądniejsze jest stosowanie macierzowej, a nie listowej reprezentacji grafów?

### Odpowiedź na egzamin

Macierz sąsiedztwa jest rozsądniejsza, gdy graf jest gęsty, liczba wierzchołków jest wystarczająco mała, często sprawdzamy istnienie lub wagę dowolnej krawędzi albo algorytm naturalnie przetwarza macierze. Wymaga Θ(V²) pamięci, ale pozwala sprawdzić krawędź w Θ(1). Lista sąsiedztwa zajmuje Θ(V+E) pamięci i pozwala iterować wyłącznie po istniejących sąsiadach, dlatego jest zwykle lepsza dla grafów rzadkich i DFS/BFS. Wybór zależy od operacji, rozmiaru grafu i rzeczywistej reprezentacji.

### Przykład

Graf nieskierowany: A—B, A—C, B—D.

| | A | B | C | D |
|---|---:|---:|---:|---:|
| A | 0 | 1 | 1 | 0 |
| B | 1 | 0 | 0 | 1 |
| C | 1 | 0 | 0 | 0 |
| D | 0 | 1 | 0 | 0 |

Lista:

```text
A: B, C
B: A, D
C: A
D: B
```

Dla nieskierowanego grafu macierz jest symetryczna. W grafie skierowanym A[i][j] nie musi równać się A[j][i]. Dla grafu ważonego zapisujemy wagi i osobny znacznik braku krawędzi (np. ∞ dla algorytmów odległościowych); nie można bezmyślnie używać zera, gdy krawędź może mieć wagę zero.

| Operacja | Macierz | Lista zwykła |
|---|---|---|
| Pamięć | Θ(V²) | Θ(V+E) |
| Sprawdzenie (u,v) | Θ(1) | O(deg(u)) |
| Przegląd sąsiadów u | Θ(V) | Θ(deg(u)) przy iteracji po sąsiadach |
| Dodanie krawędzi | Θ(1) | O(1) przy dopisywaniu bez kontroli duplikatów |
| Usunięcie krawędzi | Θ(1) | O(deg(u)) bez uchwytu |
| BFS / DFS całego grafu | O(V²) | Θ(V+E) |

Dla listy z hash setem sprawdzanie krawędzi może mieć oczekiwany O(1), kosztem większych narzutów. Dla grafu nieskierowanego lista przechowuje każdy zwykły odcinek dwukrotnie, ale asymptotycznie nadal Θ(V+E).

### Przykład ilościowy

Dla V=10 000 macierz ma 100 mln komórek. Przy 4 bajtach na komórkę zajmuje około 400 MB (około 381 MiB) bez narzutów. Macierz bitowa grafu nieważonego zajęłaby około 12,5 MB. Jeśli E=30 000 nieskierowanych krawędzi, lista przechowuje 60 000 identyfikatorów sąsiadów (240 kB przy 4 bajtach na identyfikator), plus indeksy i narzuty. Przy prawie pełnym grafie E=Θ(V²) oba podejścia mają ten sam rząd pamięci i gęsta macierz może być efektywniejsza.

### Dopytania komisji

**Czy macierz sąsiedztwa jest macierzą incydencji?** Nie. Macierz sąsiedztwa ma V×V, a incydencji V×E i opisuje związki wierzchołków z krawędziami.

**Jak wykorzystać potęgi macierzy?** Dla macierzy 0/1 grafu, element (A^k)[i][j] liczy spacery długości k od i do j (przy zwykłej arytmetyce). To spacery, niekoniecznie proste ścieżki.

**Ciekawostka:** CSR (compressed sparse row) przechowuje sąsiadów w jednej zwartej tablicy i indeksy początku kolejnych wierszy. Łączy oszczędność pamięci grafów rzadkich z lepszą lokalnością niż wiele małych list wiązanych.

---

## 35. Wyjaśnij, na czym polega problem znalezienia maksymalnego przepływu w grafie.

### Odpowiedź na egzamin

Problem maksymalnego przepływu dotyczy skierowanej sieci z wyróżnionym źródłem s, ujściem t oraz nieujemnymi przepustowościami krawędzi. Szukamy przepływu o największej wartości ze źródła do ujścia, spełniającego ograniczenia przepustowości oraz zachowanie przepływu w każdym wierzchołku innym niż s i t. Ford–Fulkerson zwiększa przepływ, znajdując ścieżki powiększające w grafie residualnym. Gdy nie ma takiej ścieżki, przepływ jest maksymalny. Twierdzenie max-flow min-cut mówi, że jego wartość równa się minimalnej przepustowości przekroju oddzielającego s od t.

### Formalna definicja

Dla każdej oryginalnej krawędzi (u,v): 0 ≤ f(u,v) ≤ c(u,v). Dla każdego v różnego od s i t:

$$
\sum_{u:(u,v)\in E} f(u,v)=\sum_{w:(v,w)\in E} f(v,w)
$$

Wartość przepływu to netto wypływ ze źródła:

$$
|f|=\sum_{v}f(s,v)-\sum_{v}f(v,s)
$$

gdzie sumujemy po istniejących krawędziach. Z zachowania przepływu wynika, że jest to także netto wpływ do ujścia.

### Przykład

```mermaid
flowchart LR
    S((s)) -->|3| A((a))
    S -->|2| B((b))
    A -->|2| T((t))
    B -->|3| T
    A -->|1| B
```

Start: f=0.

1. Ścieżka s→a→t, wąskie gardło min(3,2)=2. Przepływ wynosi 2.
2. Ścieżka s→b→t, wąskie gardło min(2,3)=2. Przepływ wynosi 4.
3. Ścieżka s→a→b→t, pozostałe przepustowości 1,1,1. Dodajemy 1. Przepływ wynosi 5.

Nie można przekroczyć 5, ponieważ ze źródła wychodzą krawędzie o łącznej przepustowości 3+2=5. Znaleziony przepływ osiąga to ograniczenie, więc jest maksymalny.

### Graf residualny i krawędzie wsteczne

Dla oryginalnej krawędzi u→v o przepustowości c i przepływie f istnieje możliwość zwiększenia przepływu o c-f w przód oraz zmniejszenia go o f przez krawędź wsteczną v→u w grafie residualnym. Jeśli oryginalne krawędzie istnieją w obu kierunkach, residualne możliwości trzeba odpowiednio uwzględnić, np. sumując je lub przechowując oddzielne pary krawędzi residualnych.

Przykład jednostkowy: s→a, s→b, a→b, a→t, b→t (wszystkie pojemność 1). Jeżeli najpierw wybierzemy s→a→b→t, to dalszy przepływ wymaga ścieżki residualnej s→b→a→t. Jej krawędź b→a cofa poprzedni przepływ na a→b. Efekt końcowy: s→a→t i s→b→t, czyli wartość 2. Bez możliwości cofania utknęlibyśmy przy 1.

### Algorytm Forda–Fulkersona i Edmondsa–Karpa

```python
from collections import deque

def edmonds_karp(n, edges, s, t):
    if s == t: raise ValueError('s i t muszą być różne')
    residual = [[0] * n for _ in range(n)]
    adj = [set() for _ in range(n)]
    for u, v, c in edges:
        residual[u][v] += c
        adj[u].add(v)
        adj[v].add(u)
    total = 0
    while True:
        parent = [-1] * n
        parent[s] = s
        q = deque([s])
        while q and parent[t] == -1:
            u = q.popleft()
            for v in adj[u]:
                if parent[v] == -1 and residual[u][v] > 0:
                    parent[v] = u
                    q.append(v)
        if parent[t] == -1:
            return total
        delta = float('inf')
        v = t
        while v != s:
            u = parent[v]
            delta = min(delta, residual[u][v])
            v = u
        v = t
        while v != s:
            u = parent[v]
            residual[u][v] -= delta
            residual[v][u] += delta
            v = u
        total += delta
```

Przykład zakłada nieujemne całkowite przepustowości, poprawne indeksy i zwraca wartość przepływu, nie rozkład na oryginalnych krawędziach. Macierz residualna wymaga Θ(V²) pamięci. Listowa implementacja z parami krawędzi może osiągnąć O(V+E) pamięci.

- Ford–Fulkerson: dowolna ścieżka powiększająca. Dla całkowitych pojemności każdy krok zwiększa wartość co najmniej o 1, stąd O((V+E)F) w typowej implementacji przeszukiwania, często zapisywane O(EF) przy pominięciu izolowanych wierzchołków, gdzie F to wartość maksimum. Jest to koszt pseudowielomianowy, bo F może być wykładnicze względem długości binarnego zapisu pojemności. Dla dowolnych niewymiernych pojemności metoda może nie zakończyć się przy niekorzystnym doborze ścieżek.
- Edmonds–Karp: wybiera przez BFS najkrótszą pod względem liczby krawędzi ścieżkę residualną. Gwarantuje O(VE²) czasu w standardowej implementacji na grafie krawędziowym, niezależnie od liczbowej wartości przepustowości. Dla powyższego kodu dochodzi inicjalizacja Θ(V²), a każda BFS korzysta z listy sąsiedztwa.
- Dinic: buduje graf poziomów za pomocą BFS i oblicza przepływ blokujący; standardowa ogólna granica O(V²E).

### Twierdzenie max-flow min-cut

Przekrój (S,T) dzieli wierzchołki tak, że s∈S, t∈T. Jego przepustowość to suma c(u,v) dla u∈S i v∈T. Każdy przepływ ma wartość co najwyżej przepustowości każdego takiego przekroju. Gdy nie ma ścieżki powiększającej, wybieramy S jako zbiór osiągalny z s w grafie residualnym. Krawędzie S→T są nasycone, a przepływy T→S są zerowe; zatem wartość przepływu równa się przepustowości tego przekroju. To jednocześnie certyfikat maksymalności przepływu i minimalności przekroju.

### Zastosowania i dopytania

- Maksymalne skojarzenie dwudzielne: źródło łączymy z lewą stroną, krawędzie między stronami mają pojemności 1, prawą stronę łączymy z ujściem pojemnościami 1. Całkowity maksymalny przepływ odpowiada skojarzeniu.
- Przepustowość sieci i transport zasobów (model uproszczony, pomija np. koszty, opóźnienia).
- Segmentacja obrazu metodami graph cut, wybrane zadania przydziału.

**Czy minimalny przekrój to najmniejsza liczba krawędzi?** Tylko przy jednostkowych pojemnościach. Ogólnie minimalizujemy sumę przepustowości.

**Czy maksymalny przepływ musi mieć unikatowy rozkład?** Nie. Wartość optymalna jest jednoznaczna, ale różne rozkłady mogą ją osiągać.

**Czy maksymalny przepływ to najkrótsza ścieżka?** Nie. Maksymalizujemy łączną ilość, a nie minimalizujemy długości pojedynczej ścieżki. BFS w Edmondsie–Karpie wybiera ścieżki powiększające dla gwarancji złożoności.

---

## 36. Przedstaw, na czym polega konstrukcja algorytmu w oparciu o programowanie dynamiczne.

### Odpowiedź na egzamin

Programowanie dynamiczne (DP) rozwiązuje problem poprzez zdefiniowanie podproblemów (stanów), zależności rekurencyjnej między nimi i warunków bazowych. Wyniki stanów są zapamiętywane, dzięki czemu nie rozwiązujemy tych samych podproblemów wielokrotnie. Stosuje się memoizację top-down albo tabulację bottom-up. W problemach optymalizacyjnych typowym warunkiem jest optymalna podstruktura, a korzyść z DP jest szczególnie duża, gdy podproblemy się nakładają. Złożoność można oszacować jako liczba stanów razy koszt przejść z pojedynczego stanu. W razie potrzeby zapamiętujemy wybory, by odtworzyć rozwiązanie, nie tylko jego wartość.

### Jak projektować DP?

1. Ustal, co ma oznaczać stan (informacja wystarczająca do kontynuacji).
2. Zdefiniuj odpowiedź końcową i warunki bazowe.
3. Wyprowadź rekurencję/przejścia, rozważ wszystkie istotne decyzje.
4. Ustal kolejność obliczania bez cyklicznych zależności lub właściwy sposób iteracji.
5. Udowodnij poprawność rekurencji (np. indukcja po rozmiarze podproblemu).
6. Policz stany, koszt przejścia i pamięć; ewentualnie zoptymalizuj pamięć.
7. Odtwórz rozwiązanie, jeśli wymagane (np. przez zapamiętane poprzedniki).

### Przykład A: minimalna liczba monet

Dla monet 1,3,4 i kwoty 6 greedy zawodzi. Definiujemy dp[x] = minimalna liczba monet o łącznej wartości x. Warunek bazowy dp[0]=0, a niedostępne stany to ∞.

$$
dp[x]=1+\min_{c\in C,\ c\le x}dp[x-c]
$$

| x | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---:|---:|---:|---:|---:|---:|---:|
| dp[x] | 0 | 1 | 2 | 1 | 1 | 2 | 2 |

Wybór dla 6: moneta 3 oraz optymalne rozwiązanie dla pozostałej kwoty 3. Dowód: każda reprezentacja niezerowej kwoty używa jakiejś ostatniej monety c. Po jej odjęciu zostaje podproblem x-c. Jeśli reszta nie jest optymalna, można ją zastąpić lepszą i poprawić całe rozwiązanie.

```python
def min_coins(coins, amount):
    # Założenie: amount >= 0 i wszystkie monety są dodatnie.
    dp = [0] + [float('inf')] * amount
    prev = [None] * (amount + 1)
    for x in range(1, amount + 1):
        for c in coins:
            if c <= x and dp[x-c] + 1 < dp[x]:
                dp[x] = dp[x-c] + 1
                prev[x] = c
    if dp[amount] == float('inf'):
        return None
    result = []
    x = amount
    while x:
        c = prev[x]
        result.append(c)
        x -= c
    return dp[amount], result
```

Koszt Θ(amount·m) dla m rodzajów monet (przy dodatniej kwocie i niepustej liście), pamięć Θ(amount). To algorytm pseudowielomianowy względem liczbowej wartości kwoty, nie jej binarnej długości.

### Przykład B: problem plecakowy 0/1

Mamy n przedmiotów o całkowitych dodatnich wagach w_i i wartościach v_i. Pojemność W jest całkowita. Każdy przedmiot można wybrać co najwyżej raz. Definiujemy dp[i][c] jako maksymalną wartość z pierwszych i przedmiotów o łącznej wadze nie większej niż c.

$$
dp[i][c]=\begin{cases}dp[i-1][c],& w_i>c\\\max(dp[i-1][c],v_i+dp[i-1][c-w_i]),& w_i\le c\end{cases}
$$

dp[0][c]=0. Odpowiedź dp[n][W]. Możliwe wybory: nie wziąć i-tego przedmiotu lub wziąć go, o ile się mieści. Rekurencja wyczerpuje te możliwości.

Dla `(waga, wartość)` = (2,3), (3,4), (4,5), W=5:

| Stan / pojemność | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|---:|
| 0 przedmiotów | 0 | 0 | 0 | 0 | 0 | 0 |
| (2,3) | 0 | 0 | 3 | 3 | 3 | 3 |
| (3,4) | 0 | 0 | 3 | 4 | 4 | 7 |
| (4,5) | 0 | 0 | 3 | 4 | 5 | 7 |

Optimum 7: przedmioty 1 i 2. Standardowo Θ(nW) czasu i Θ(nW) pamięci. Gdy interesuje nas sama wartość, można użyć jednego wiersza:

```python
def knapsack(items, W):
    dp = [0] * (W + 1)
    for w, v in items:
        for c in range(W, w - 1, -1):
            dp[c] = max(dp[c], dp[c-w] + v)
    return dp[W]
```

Iteracja po c malejąco jest krytyczna: `dp[c-w]` musi reprezentować poprzedni etap, bez bieżącego przedmiotu. Gdybyśmy szli rosnąco, moglibyśmy użyć tego samego przedmiotu wielokrotnie (wariant unbounded knapsack). Pamięć spada do Θ(W); proste odtwarzanie wszystkich wyborów wymaga dodatkowych danych lub ponownych obliczeń.

### Top-down a bottom-up

| Cecha | Memoizacja | Tabulacja |
|---|---|---|
| Sposób | Rekurencja + cache | Iteracyjna kolejność stanów |
| Obliczane stany | Zwykle tylko osiągnięte | Zwykle cały zaplanowany zakres |
| Stos | Może być duży | Zwykle brak rekurencji |
| Pamięć | Cache i stos | Tablica, czasem zredukowana |
| Zaleta | Naturalna rekurencja | Kontrola kolejności i lokalności |

DP może dotyczyć nie tylko optymalizacji, ale też zliczania (liczba ścieżek), rozpoznawania (CYK), prawdopodobieństw (np. forward algorithm) i problemów decyzyjnych.

### Dopytania komisji

**Czy przechowywanie wyników zawsze daje wielomianowy algorytm?** Nie. Liczba stanów może być wykładnicza, np. DP po podzbiorach. Algorytm Held–Karpa dla TSP ma O(n²2^n) czasu i O(n2^n) pamięci.

**Dlaczego plecak 0/1 pozostaje NP-trudny mimo O(nW)?** W może być ogromne względem liczby bitów potrzebnych do jego zapisania. Jest to algorytm pseudowielomianowy, nie wielomianowy względem długości wejścia w ogólności.

**Czy każde zastosowanie cache to programowanie dynamiczne?** Nie. Samo cache'owanie nie definiuje struktury podproblemów. DP opiera się na dobrze określonych stanach i poprawnej zależności między nimi.

**Jak połączyć DP z grafami?** Stany można traktować jako wierzchołki grafu zależności, a przejścia jako krawędzie. W DAG najkrótsze ścieżki można liczyć w kolejności topologicznej jako DP. Floyd–Warshall rozbudowuje zbiór dopuszczonych wierzchołków pośrednich.

---

## Powtórka przed egzaminem

- Uzasadnij dolne ograniczenie Ω(n log n) dla sortowania porównaniowego i pokaż, dlaczego counting sort go nie łamie.
- Podaj kontrprzykład zachłannego wydawania reszty oraz argument wymiany dla zajęć.
- Napisz trzy pętle Floyda–Warshalla i wyjaśnij ich kolejność.
- Dla T1(n)=2n³ i T2(n)=500n² oblicz punkt przecięcia: n=250 dla dodatniego n.
- Porównaj pamięć macierzy i listy dla drzewa o V wierzchołkach.
- Zdefiniuj graf residualny i podaj przykład, w którym konieczne jest cofnięcie przepływu.
- Wyjaśnij, dlaczego iteracja malejąca jest potrzebna w jednowymiarowym DP plecaka 0/1.

## Źródła do pogłębienia

- Cormen, Leiserson, Rivest, Stein, *Introduction to Algorithms* (CLRS).
- Kleinberg, Tardos, *Algorithm Design*.
- [MIT OpenCourseWare: Introduction to Algorithms](https://ocw.mit.edu/courses/6-006-introduction-to-algorithms-fall-2011/)
- [CP-Algorithms: Floyd–Warshall](https://cp-algorithms.com/graph/all-pair-shortest-path-floyd-warshall.html)
- [CP-Algorithms: Edmonds–Karp](https://cp-algorithms.com/graph/edmonds_karp.html)
