# Wstęp do informatyki

Pytania 10–28 | semestr 1 | wspólne dla wszystkich ścieżek

Źródło pytań: `pytania_na_egzamin_dyplomowy_inzynierski.pdf`, s. 1. Opracowanie dydaktyczne, nie oficjalny klucz. Przykłady dotyczą głównie C, C#, Pythona i Javy. Niektóre własności zależą od konkretnego języka i implementacji.

## Spis pytań

10. EBNF
11. Aspekty języka programowania
12. Mechanizmy ochrony przed błędami
13. Procedury i funkcje
14. Typy numeryczne
15. Typy strukturalne
16. UTF-8
17. Przekazywanie parametrów
18. Lambda
19. Rekurencja
20. Przydział pamięci
21. Nadmiar stałopozycyjny
22. Kod U2
23. Zapis wyrażeń
24. Paradygmaty
25. Interpretacja i kompilacja
26. Rząd złożoności
27. Nierozstrzygalność
28. Budowa komputera

---

## 10. Notacja EBNF, zastosowanie, symbole występujące w notacji, pojęcie produkcji.

### Odpowiedź na egzamin

EBNF (Extended Backus–Naur Form) to metanotacja służąca do formalnego opisu składni języków. Gramatyka składa się z produkcji, które określają, jak można zastąpić symbol nieterminalny ciągiem symboli terminalnych i nieterminalnych. EBNF rozszerza BNF o wygodny zapis powtórzeń, opcjonalności i grupowania. Jest wykorzystywana m.in. w specyfikacjach języków programowania, formatach danych oraz przy projektowaniu parserów.

### Symbole i przykład

Przyjmijmy popularną konwencję zbliżoną do ISO EBNF (istnieją inne dialekty, np. z `::=` i bez przecinków).

| Zapis | Znaczenie |
|---|---|
| `A = ... ;` | produkcja definiująca nieterminal A |
| `"x"` | terminal, dosłowny symbol |
| `A, B` | konkatenacja |
| `A \| B` | alternatywa |
| `[ A ]` | element opcjonalny: zero lub raz |
| `{ A }` | powtórzenie zero lub więcej razy |
| `( A )` | grupowanie |
| `(* ... *)` | komentarz |

```ebnf
cyfra = "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" ;
liczba = [ "-" ], cyfra, { cyfra } ;
wyrazenie = skladnik, { ("+" | "-"), skladnik } ;
skladnik = atom, { ("*" | "/"), atom } ;
atom = liczba | "(", wyrazenie, ")" ;
```

Gramatyka dopuszcza `-123` oraz `2+3*4`. Nie dopuszcza pustej liczby, bo pierwsza `cyfra` jest obowiązkowa. Rozdzielenie poziomów `wyrazenie` i `skladnik` koduje priorytet mnożenia nad dodawaniem. EBNF sama nie wyznacza sposobu obliczania wyniku; parser może utworzyć drzewo, a semantyka określa jego interpretację.

Produkcja w gramatyce bezkontekstowej ma postać A → α, gdzie A jest pojedynczym nieterminalem, a α ciągiem terminali i nieterminali (może być pusty). Regułę `A = { B };` można zastąpić produkcjami `A → B A | ε`. Zapis EBNF nie zwiększa mocy wyrazu typowej gramatyki bezkontekstowej; upraszcza zapis.

### Dopytania i pułapki

**Czym różni się terminal od nieterminala?** Terminal należy do alfabetu języka (na poziomie parsera może być tokenem), a nieterminal jest nazwą konstrukcji składniowej.

**Czy EBNF gwarantuje jednoznaczność gramatyki?** Nie. Reguła `E = E, "+", E | E, "*", E | liczba;` może dać więcej niż jedno drzewo dla `2+3*4`.

**Czy gramatyka sprawdzi, czy zmienna została zadeklarowana?** Zwykła gramatyka opisuje głównie składnię. Takie zależności bada analiza semantyczna lub dodatkowe reguły.

---

## 11. Przedstaw aspekty języka programowania.

### Odpowiedź na egzamin

Język programowania można opisywać przez składnię (jak poprawnie zapisać program), semantykę (co konstrukcje znaczą), oraz pragmatykę (jak język jest używany w praktyce). Wyróżnia się także warstwę leksykalną, system typów, model wykonania i pamięci, paradygmaty oraz sposób implementacji. Wszystkie te aspekty wpływają na poprawność, czytelność, bezpieczeństwo i wydajność programów.

### Rozwinięcie na jednym przykładzie

```c
int x = 2 + 3 * 4;
```

- Leksyka: `int`, `x`, `=`, literały, operatory i średnik tworzą tokeny.
- Składnia: deklaracja z inicjalizatorem jest zgodna z regułami języka; `3 * 4` ma wyższy priorytet niż `2 + ...`.
- Semantyka statyczna: sprawdzenie typów i zgodności deklaracji. Semantyka dynamiczna: obliczenie wartości 14 i inicjalizacja `x`.
- Pragmatyka: czy nazwa `x` jasno oddaje przeznaczenie? Czy konstrukcja ułatwia utrzymanie programu?

Inne osie klasyfikacji: statyczne/dynamiczne typowanie, zarządzanie pamięcią ręczne/automatyczne, imperatywność/deklaratywność, modele współbieżności, kompilacja/interpretacja.

### Dopytania

**Czy poprawna składnia oznacza poprawny program?** Nie. `int x = 1 / y;` może mieć poprawną składnię, a przy `y = 0` prowadzić do błędu wykonania lub niezdefiniowanego zachowania (zależnie od języka).

**Jak formalnie definiować semantykę?** Operacyjnie (reguły kroków wykonania), denotacyjnie (odwzorowania matematyczne) lub aksjomatycznie (warunki logiczne, np. trójki Hoare'a).

**Uwaga:** pytanie jest ogólne, a PDF nie zawiera definicji używanej na wykładzie. Składnia, semantyka i pragmatyka to bezpieczny punkt wyjścia; warto porównać terminologię z materiałami prowadzącego.

---

## 12. Omów mechanizmy języka programowania zabezpieczające przed błędami.

### Odpowiedź na egzamin

Języki ograniczają błędy m.in. przez system typów, reguły zakresu widoczności i inicjalizacji, kontrolę dostępu, kontrolę zakresu indeksów, zarządzanie pamięcią, mechanizmy obsługi wyjątków oraz kontrakty i niezmienniki. Część błędów wykrywana jest statycznie przed uruchomieniem, część podczas wykonania. Mechanizmy te zwiększają bezpieczeństwo, ale nie gwarantują poprawności logiki programu.

| Mechanizm | Przed czym chroni | Przykład |
|---|---|---|
| Typowanie statyczne | Niepoprawne operacje na typach | przypisanie `string` do `int` w C# |
| Kontrola zakresu | Odczyt/zapis poza tablicą | Java zgłasza `ArrayIndexOutOfBoundsException` |
| Null safety | Przypadkowe użycie null | Kotlin `String?`, sprawdzanie nullable w C# |
| Hermetyzacja | Naruszanie wewnętrznego stanu | `private`, publiczne metody walidujące |
| Zarządzanie pamięcią | Część wycieków, dangling pointers, use-after-free | GC w Javie; ownership/borrowing w Rust |
| Wyjątki | Niekontrolowane kontynuowanie po błędzie | `try/catch/finally` |
| Kontrakty / asercje | Naruszenia założeń i niezmienników | `assert x >= 0` |
| Immutability | Niezamierzone zmiany stanu | niemodyfikowalne obiekty, `const` w odpowiednim znaczeniu |

Przykład hermetyzacji:

```csharp
public class Konto
{
    public decimal Saldo { get; private set; }
    public void Wyplac(decimal kwota)
    {
        if (kwota <= 0 || kwota > Saldo)
            throw new ArgumentOutOfRangeException(nameof(kwota));
        Saldo -= kwota;
    }
}
```

Nie można dowolnie zmienić salda z zewnątrz; metoda chroni niezmiennik `Saldo >= 0` w tym uproszczonym modelu. Nie gwarantuje jednak bezpieczeństwa współbieżnego.

### Dopytania

**Statyczne a dynamiczne typowanie?** Statyczne weryfikuje ograniczenia typów przed uruchomieniem; dynamiczne sprawdza poprawność wielu operacji w czasie wykonania. Dynamiczny nie znaczy beztypowy.

**Czy GC wyklucza wycieki?** Nie. Obiekty, które nadal są osiągalne, mogą być niepotrzebnie przechowywane; zasoby takie jak uchwyty plików wymagają dodatkowej obsługi.

**Czy asercje są odpowiednie do walidacji danych użytkownika?** Zwykle nie: mogą być wyłączone w niektórych konfiguracjach. Walidacja wejścia powinna działać zawsze.

**Ciekawostka:** testy, linting i analizatory statyczne wspierają bezpieczeństwo, ale nie wszystkie są mechanizmami samego języka. Należy odróżniać język od narzędzi.

---

## 13. Przedstaw cele stosowania procedur i funkcji.

### Odpowiedź na egzamin

Procedury i funkcje to podprogramy pozwalające wydzielić wielokrotnie wykorzystywany fragment logiki pod nazwą i interfejsem. Służą dekompozycji problemu, abstrakcji, eliminacji duplikacji, modularności, testowalności i czytelności. W klasycznym rozróżnieniu funkcja zwraca wartość, a procedura przede wszystkim wykonuje operację. Nie wszystkie języki rozróżniają je składniowo, a funkcje mogą mieć efekty uboczne.

```c
int max(int a, int b) { return a > b ? a : b; }
void wypisz_wynik(int wynik) { printf("%d\n", wynik); }
```

W C oba podprogramy są formalnie funkcjami; drugi ma typ wyniku `void`. Interfejs ukrywa sposób działania: użytkownik `max` nie musi wiedzieć, czy użyto `if`, czy operatora warunkowego.

Dobra funkcja ma spójny cel, jasno określone parametry, wynik i zachowanie w przypadkach brzegowych. Czysta funkcja zależy od argumentów i nie wywołuje obserwowalnych efektów ubocznych; ułatwia testowanie, memoizację i rozumowanie. Procedura zapisująca do bazy jest potrzebna, ale nie jest czysta.

### Dopytania

**Czy wywołanie funkcji ma koszt?** Zwykle tak (przekazanie argumentów, zapis adresu powrotu, ewentualne ramki stosu). Kompilator może stosować inlining, jeśli zachowuje semantykę.

**Co to kontrakt funkcji?** Warunki wstępne, warunki końcowe i ewentualne niezmienniki. Np. `sqrt(x)` na liczbach rzeczywistych wymaga `x >= 0`.

**Pułapka:** unikanie duplikacji nie oznacza tworzenia funkcji dla każdej pojedynczej instrukcji; zbyt wiele przypadkowych abstrakcji pogarsza czytelność.

---

## 14. Omów typy numeryczne w językach programowania – różnice, zastosowania.

### Odpowiedź na egzamin

Typy numeryczne reprezentują liczby z określonym zakresem, precyzją i zasadami wykonywania operacji. Najważniejsze grupy to typy całkowite ze znakiem i bez znaku, zmiennoprzecinkowe, stałoprzecinkowe lub dziesiętne, liczby całkowite dowolnej precyzji oraz, w niektórych językach lub bibliotekach, liczby zespolone i wymierne. Dobór zależy od oczekiwanych wartości, dokładności i kosztu obliczeń.

| Typ (przykłady) | Własności | Zastosowanie |
|---|---|---|
| 32-bit signed int | -2^31 do 2^31-1, dokładne całkowite w zakresie | liczniki, indeksy |
| 32-bit unsigned int | 0 do 2^32-1 | bitmaski, dane binarne |
| IEEE 754 binary32 (`float`) | 24 bity precyzji znaczącej, ok. 7 cyfr dziesiętnych | grafika, duże tablice numeryczne |
| IEEE 754 binary64 (`double`) | 53 bity precyzji znaczącej, ok. 15–16 cyfr | obliczenia naukowe |
| `decimal` (C#) | dziesiętna skala i ograniczona precyzja | kwoty, rozliczenia |
| `BigInteger`, Python `int` | dowolna precyzja ograniczona pamięcią | duże całkowite, kryptografia |
| `complex`, `Fraction` | zespolone / dokładne wymierne (dla `Fraction`) | sygnały, algebra |

Rozmiar C `int` zależy od platformy; powyżej chodzi o typ o jawnej szerokości 32 bitów. Typ zmiennoprzecinkowy zapisuje znak, wykładnik oraz znaczącą część liczby; liczba reprezentowalnych wartości jest skończona i odstępy między nimi zależą od skali.

```python
print(0.1 + 0.2)  # 0.30000000000000004
from decimal import Decimal
print(Decimal("0.1") + Decimal("0.2"))  # 0.3
```

W binarnym floating point 0,1 ma nieskończone rozwinięcie binarne; zapis musi je zaokrąglić. W pieniądzach można stosować całkowite grosze lub typ dziesiętny oraz jawne zasady zaokrąglania. Typ dziesiętny nie pozwala dokładnie zapisać wszystkich liczb (np. 1/3).

### Dopytania

**Co oznaczają NaN i Inf?** Specjalne wartości IEEE 754 (odpowiednio wynik niebędący liczbą, np. 0/0 w odpowiedniej arytmetyce, i nieskończoność). Język może też zgłosić wyjątek zamiast zwracać taką wartość.

**Czy double dokładnie reprezentuje dowolną liczbę całkowitą?** Nie. Reprezentuje wszystkie całkowite w zakresie od -2^53 do 2^53, ale potem nie wszystkie kolejne wartości.

**Czy porównanie float przez `==` jest zawsze błędem?** Nie, ale przy wynikach obliczeń często należy uwzględnić tolerancję absolutną i względną, np. `math.isclose` w Pythonie.

---

## 15. Wymień przykłady typów strukturalnych.

### Odpowiedź na egzamin

Typy strukturalne (złożone) buduje się z innych typów. Przykładami są tablice, rekordy/struktury, krotki, unie i typy wariantowe, a w szerszym ujęciu kolekcje, np. listy, zbiory i słowniki. Umożliwiają reprezentację wielu wartości oraz zależności między nimi jako jednej jednostki. Należy odróżniać pojęcie typu złożonego od typowania strukturalnego, które jest zasadą zgodności typów na podstawie ich budowy.

| Typ | Charakterystyka | Przykład |
|---|---|---|
| Tablica | Elementy tego samego typu, indeksowanie | `int a[10]` w C |
| Rekord / struktura | Nazwane pola, często różnych typów | `struct Student` |
| Krotka | Uporządkowane pola określonych typów | `(int, string)` w C# |
| Unia | Warianty współdzielące pamięć (C) | `union Value` |
| Typ sumy | Wartość jednego z oznaczonych wariantów | `Option<T>` w Rust |
| Lista / mapa / zbiór | Kolekcje o określonych operacjach | `List<T>`, `Dictionary<K,V>` |

```c
struct Student {
    int id;
    char name[32];
    double grade;
};
```

Rekord reprezentuje iloczyn typów: wszystkie pola istnieją jednocześnie. Typ sumy reprezentuje alternatywę: np. `None` albo `Some(value)`. W C zwykła unia nie przechowuje automatycznie znacznika aktywnego pola; często łączy się ją z `enum` w strukturze.

### Dopytania

**Czym różni się tablica od rekordu?** Tablica ma elementy jednego typu indeksowane pozycją; rekord składa się z nazwanych pól o potencjalnie różnych typach.

**Czy `struct` zajmuje dokładnie sumę rozmiarów pól?** Nie zawsze. W C kompilator może dodać padding dla wyrównania pamięci.

**Pułapka:** lista jako abstrakcyjny typ danych nie musi być listą wiązaną. Python `list` jest dynamiczną tablicą referencji w CPythonie.

---

## 16. Przedstaw ideę reprezentacji znaków w kodzie UTF-8.

### Odpowiedź na egzamin

UTF-8 jest kodowaniem Unicode o zmiennej długości, reprezentującym wartości skalarne Unicode za pomocą od jednego do czterech bajtów. Pierwszy bajt informuje o długości sekwencji, a kolejne bajty mają prefiks `10`. Znaki ASCII zachowują jednobajtową reprezentację. UTF-8 pozwala reprezentować tekst wielu języków i jest szeroko stosowane w Internecie oraz systemach UNIX.

| Zakres wartości skalarnej | Bajty | Wzorzec bitowy |
|---|---:|---|
| U+0000–U+007F | 1 | `0xxxxxxx` |
| U+0080–U+07FF | 2 | `110xxxxx 10xxxxxx` |
| U+0800–U+FFFF (bez surogatów) | 3 | `1110xxxx 10xxxxxx 10xxxxxx` |
| U+10000–U+10FFFF | 4 | `11110xxx 10xxxxxx 10xxxxxx 10xxxxxx` |

### Przykład kodowania litery ą

`ą` = U+0105 = 261 dziesiętnie. Liczba mieści się w 11 bitach: `00100 000101`. Wstawiamy je do wzorca dwubajtowego:

```text
11000100 10000101 = C4 85
```

```python
for s in ["A", "ą", "€", "😀"]:
    print(s, hex(ord(s)), s.encode("utf-8").hex(), len(s.encode("utf-8")))
# A   0x41     41        1
# ą   0x105    c485      2
# €   0x20ac   e282ac    3
# 😀  0x1f600  f09f9880  4
```

### Unicode to nie UTF-8

Unicode określa m.in. repertuar znaków, punkty kodowe i właściwości. UTF-8 określa sposób ich zapisania jako bajty. Ten sam punkt kodowy może być zapisany w UTF-16 lub UTF-32. UTF-8 nie wymaga określania kolejności bajtów jak wielobajtowe jednostki kodowe UTF-16/32.

Znak postrzegany przez człowieka (grapheme cluster) może składać się z wielu punktów kodowych, np. litera `a` i znak łączący ogonek. Dlatego liczba bajtów, punktów kodowych i widocznych znaków nie musi być równa.

### Dopytania

**Dlaczego nie można przejść do n-tego znaku przez `n * 1`?** Kodowanie ma zmienną długość; zwykle trzeba wyznaczyć granice jednostek lub korzystać z indeksu pomocniczego.

**Czy dowolna sekwencja pasująca do wzorca jest poprawna?** Nie. Należy odrzucać nadmiarowo długie kodowania, surogaty U+D800–U+DFFF i wartości powyżej U+10FFFF.

**Ciekawostka:** bajty kontynuacji mają prefiks `10`, co umożliwia odnalezienie granic sekwencji. Współczesny UTF-8 nie używa sekwencji pięcio- ani sześciobajtowych.

---

## 17. Przedstaw sposoby przekazywania parametrów do procedur i funkcji.

### Odpowiedź na egzamin

Najważniejsze mechanizmy to przekazywanie przez wartość, przez referencję, przez wynik i przez wartość-wynik. Spotyka się także przekazywanie przez nazwę oraz mechanizmy leniwe. Przez wartość funkcja otrzymuje wartość argumentu; przez referencję uzyskuje alias do zmiennej wywołującego. Trzeba odróżnić przekazywanie referencji jako wartości od przekazywania samej zmiennej przez referencję.

| Mechanizm | Co otrzymuje podprogram? | Czy może zmienić zmienną wywołującego? |
|---|---|---|
| Call by value | Wartość argumentu | Nie przez samo przypisanie do parametru |
| Call by reference | Alias zmiennej | Tak |
| Call by result | Parametr wyjściowy kopiowany przy powrocie | Tak, po zakończeniu |
| Value-result | Kopia na wejściu, kopiowanie na wyjściu | Tak, przy powrocie |
| Call by name | Wyrażenie odczytywane/obliczane przy użyciu, w kontekście wywołującego | Zależnie od konstrukcji |
| Call by need | Leniwie obliczona i zapamiętana wartość | Zwykle nie służy do modyfikacji zmiennej |

### C: wartość i wartość wskaźnika

```c
void increment(int x) { x++; }
void increment_ptr(int *p) { (*p)++; }

int a = 5;
increment(a);      // a nadal 5
increment_ptr(&a); // a teraz 6
```

C przekazuje argumenty przez wartość, także wskaźniki. `p` jest kopią adresu, ale dereferencja daje dostęp do oryginalnego obiektu. Nie jest to formalne przekazywanie parametru przez referencję jak w C++ `int&`.

### C# i Python

```csharp
static void Increment(ref int x) { x++; }
static void Create(out int x) { x = 42; }
```

`ref` pozwala modyfikować oryginalną zmienną, a `out` jest parametrem wyjściowym, również przekazywanym przez referencję z regułą obowiązkowego przypisania. Nie jest to dosłownie copy-out z tabeli powyżej. C# `in` przekazuje referencję tylko do odczytu (mogą wystąpić kopie zależnie od użycia).

```python
def f(xs):
    xs.append(3)  # modyfikuje współdzielony obiekt
    xs = [9]      # tylko lokalnie wiąże nazwę xs z innym obiektem

a = [1, 2]
f(a)
print(a)  # [1, 2, 3]
```

Python stosuje call by sharing (nazywane też pass by assignment). Java zawsze przekazuje przez wartość, również wartości referencji do obiektów. Mutacja obiektu nie dowodzi przekazywania zmiennej przez referencję.

### Dopytania

**Dlaczego można zamienić dwa inty w C przez wskaźniki?** Funkcja otrzymuje adresy i zapisuje wartości pod nimi.

**Co to aliasing?** Dwa parametry mogą wskazywać ten sam obiekt. Przy efektach ubocznych kolejność operacji ma znaczenie; w copy-in/copy-out kolejność kopiowania również może mieć znaczenie.

---

## 18. Omów funkcję lambda i podaj zastosowanie.

### Odpowiedź na egzamin

Lambda to zapis funkcji jako wyrażenia, często bez nadawania jej osobnej nazwy. Umożliwia przekazywanie zachowania jako wartości, np. do sortowania, filtrowania, mapowania, obsługi zdarzeń i tworzenia funkcji wyższego rzędu. W wielu językach lambda może przechwytywać zmienne z otoczenia, tworząc domknięcie (closure).

```python
students = [("Ala", 4.5), ("Bartek", 5.0), ("Celina", 3.0)]
print(sorted(students, key=lambda s: s[1], reverse=True))

def multiplier(k):
    return lambda x: k * x

times3 = multiplier(3)
print(times3(7))  # 21
```

```csharp
var good = students.Where(s => s.Grade >= 4.0);
```

Funkcja wyższego rzędu przyjmuje funkcję lub zwraca funkcję. W przykładzie `sorted` otrzymuje funkcję wyznaczającą klucz, a `multiplier` zwraca funkcję z przechwyconym `k`.

### Dopytania i ciekawostki

**Czy lambda musi być anonimowa?** Wyrażenie lambda nie potrzebuje własnej deklarowanej nazwy, ale jego wynik można przypisać do zmiennej i potem wywołać.

**Co to late binding w Pythonie?** Domknięcie odczytuje bieżącą wartość przechwyconej zmiennej przy wywołaniu, dlatego `[lambda: i for i in range(3)]` daje funkcje zwracające 2. `[lambda i=i: i for i in range(3)]` wiąże bieżącą wartość przez domyślny argument.

**Czy lambda zawsze jest czysta?** Nie. Może mieć skutki uboczne, o ile język na to pozwala. W Pythonie składnia `lambda` ogranicza ciało do pojedynczego wyrażenia.

**Ciekawostka:** nazwa pochodzi z rachunku lambda, matematycznego modelu funkcji i obliczeń.

---

## 19. Omów pojęcie rekurencji, zastosowanie, wady i zalety.

### Odpowiedź na egzamin

Rekurencja polega na definiowaniu rozwiązania problemu przez rozwiązania mniejszych lub prostszych instancji tego samego problemu. Funkcja rekurencyjna wywołuje siebie bezpośrednio lub pośrednio przez inne funkcje. Potrzebuje przypadku bazowego i kroku, który zbliża obliczenie do zakończenia. Jest naturalna dla drzew, DFS, dziel i zwyciężaj oraz struktur zdefiniowanych rekurencyjnie. Zalety to zgodność kodu z definicją i często prostszy dowód poprawności. Wady obejmują koszt wywołań, pamięć stosu i ryzyko niepotrzebnych powtórzeń lub przepełnienia stosu.

```python
def factorial(n):
    if n < 0: raise ValueError("n musi byc nieujemne")
    if n <= 1: return 1
    return n * factorial(n - 1)
```

`factorial(4) = 4 * (3 * (2 * 1)) = 24`. Wywołania budują stos, a powroty redukują wyrażenia. Liczba wywołań i głębokość: Θ(n). Przy założeniu stałego kosztu mnożenia czas Θ(n); dla dowolnie dużych liczb koszt operacji arytmetycznych rośnie.

### Rekurencja naiwna vs memoizacja

```python
from functools import cache
@cache
def fib(n):
    if n < 0: raise ValueError()
    if n < 2: return n
    return fib(n - 1) + fib(n - 2)
```

Bez cache liczba wywołań rośnie wykładniczo, Θ(φ^n), gdzie φ ≈ 1,618. Z cache każdy stan jest obliczany raz: Θ(n) wywołań istotnych, Θ(n) stanów i głębokość Θ(n), przy stałokosztowej arytmetyce. Wersja iteracyjna potrzebuje tylko dwóch poprzednich wartości.

### Rodzaje i dopytania

- Rekurencja bezpośrednia: A wywołuje A. Pośrednia: A → B → A.
- Rekurencja ogonowa: wywołanie rekurencyjne jest ostatnią operacją obliczeniową; nie trzeba wykonywać dalszego mnożenia/dodawania po powrocie. Niektóre implementacje mogą eliminować ramki stosu, ale Python tego nie gwarantuje.
- Rekurencja rozgałęziona: więcej niż jedno wywołanie, np. DFS drzewa binarnego albo mergesort.

**Czy rekurencja jest zawsze wolniejsza od iteracji?** Nie. Zależy od algorytmu, implementacji i optymalizacji. Wiele algorytmów można zapisać w obu formach.

**Jak udowodnić poprawność i zakończenie?** Indukcją po rozmiarze problemu i wykazaniem, że każde wywołanie zmniejsza dobrze ufundowaną miarę, np. nieujemne `n`.

---

## 20. Podaj sposoby przydziału pamięci dla zmiennych.

### Odpowiedź na egzamin

Klasycznie wyróżnia się przydział statyczny, automatyczny (często realizowany przez stos) i dynamiczny (często realizowany przez stertę). Pamięć statyczna istnieje przez całe wykonanie programu, automatyczna jest związana z wejściem i wyjściem z odpowiedniego bloku/wywołania, a dynamiczna jest przydzielana na żądanie i zwalniana ręcznie lub automatycznie. Można wyróżnić także pamięć lokalną wątku (thread-local storage).

```c
#include <stdlib.h>
int global = 10;       // statyczny czas życia
void f(void) {
    static int calls;  // statyczny czas życia, lokalny zakres
    int local = 7;     // automatyczny czas życia
    int *p = malloc(sizeof *p); // p: automatyczna zmienna, obiekt: dynamiczny
    if (!p) return;
    *p = local;
    calls++;
    free(p);
}
```

| Obszar (typowy układ procesu) | Rola |
|---|---|
| `.text` | Kod maszynowy |
| `.rodata` | Część stałych tylko do odczytu |
| `.data` | Zainicjalizowane dane statyczne |
| `.bss` | Dane statyczne zerowane na starcie |
| Heap | Dynamiczne alokacje |
| Stack | Ramki wywołań, część zmiennych automatycznych |
| TLS | Dane odrębne dla wątku |

To model implementacyjny, nie gwarantowany fizyczny układ wszystkich języków. Optymalizator może trzymać zmienną w rejestrze lub całkiem ją wyeliminować. W językach z GC pamięć obiektu może być odzyskana, gdy nie jest już osiągalny; dokładny moment zależy od mechanizmu.

### Dopytania

**Zakres widoczności a czas życia?** Zakres określa, gdzie można odwołać się do nazwy; czas życia określa, kiedy obiekt istnieje. `static int calls` ma zakres lokalny, lecz czas życia całego programu.

**Dlaczego nie można zwracać adresu zwykłej zmiennej lokalnej C?** Po wyjściu z funkcji jej czas życia się kończy; użycie wskaźnika do nieistniejącego obiektu jest błędne.

**Czy sterta to ta sama struktura co heap w algorytmach?** Nie. W zarządzaniu pamięcią heap oznacza obszar dynamicznej alokacji, a kopiec algorytmiczny to struktura danych.

---

## 21. Wynikiem czego jest nadmiar w obliczeniach stałopozycyjnych? Przedstaw sposób wykrywania go przez procesor.

### Odpowiedź na egzamin

Nadmiar (overflow) występuje, gdy matematyczny wynik operacji nie mieści się w zakresie reprezentacji przy ustalonej liczbie bitów i położeniu przecinka. W arytmetyce bez znaku przy dodawaniu wykrywa się go za pomocą przeniesienia poza najstarszy bit. W arytmetyce ze znakiem w kodzie U2 overflow dodawania następuje, gdy dwa argumenty o tym samym znaku dają wynik o przeciwnym znaku. Sprzęt może wykryć go jako XOR przeniesienia do i z najstarszego bitu. Procesory takie jak x86 udostępniają flagi CF i OF, odpowiadające odpowiednio przeniesieniu i nadmiarowi ze znakiem.

### Przykład 8-bitowy U2

Zakres: -128…127.

```text
  01111111  = 127
+ 00000001  =   1
----------
  10000000  = -128 (interpretacja 8-bit U2)
```

OF = 1, CF = 0. Poprawny wynik 128 nie mieści się w signed 8-bit, mimo że mieści się w unsigned 8-bit.

```text
  11111111  = 255 unsigned / -1 signed
+ 00000001  = 1
----------
1 00000000  = 0 (dolne 8 bitów)
```

CF = 1, OF = 0. Dla signed -1+1=0 nie ma nadmiaru, a dla unsigned 255+1=256 wychodzi poza zakres.

Dla dodawania w U2: `OF = carry_into_MSB XOR carry_out_of_MSB`. Równoważnie: znaki składników są równe, a znak wyniku jest inny. Dla odejmowania overflow występuje, gdy znaki argumentów są różne, a znak wyniku różni się od znaku odjemnej. W x86 CF dla odejmowania oznacza pożyczkę (inne architektury mogą używać innej konwencji).

### Przecinek stały

Jeśli signed 8-bit przechowuje całkowite k interpretowane jako k/16, zakres to -8…7,9375, krok 0,0625. Dodawanie kodów odpowiada dodawaniu reprezentowanych liczb, o ile wynik mieści się w zakresie. Przy mnożeniu trzeba skorygować skalę i kontrolować precyzję/zakres.

### Dopytania

**Czy sprzęt i język zachowują się tak samo?** Nie. W C overflow signed przy zwykłym dodawaniu w odpowiednim typie jest niezdefiniowanym zachowaniem, unsigned działa modulo 2^n. W C# kontekst `checked` może zgłosić wyjątek; Python `int` rośnie dynamicznie.

**Czy overflow jest tym samym co utrata precyzji?** Nie. Overflow to wyjście poza zakres; zaokrąglenie może wystąpić mimo pozostania w zakresie.

---

## 22. Przedstaw sposób kodowania liczb w systemie U2.

### Odpowiedź na egzamin

U2 (uzupełnienie do dwóch, two's complement) to sposób reprezentacji całkowitych liczb ze znakiem w n bitach, gdzie bit najbardziej znaczący ma wagę -2^(n-1), a pozostałe dodatnie wagi potęg dwójki. Zakres to od -2^(n-1) do 2^(n-1)-1. Liczbę ujemną -x można zakodować jako 2^n-x lub przez negację wszystkich bitów dodatniego x i dodanie jedynki, zachowując n bitów. U2 ma jedno zero i pozwala używać tego samego sumatora do dodawania liczb ze znakiem i bez znaku.

$$
x=-b_{n-1}2^{n-1}+\sum_{i=0}^{n-2}b_i2^i
$$

### Przykład: -13 w 8 bitach

```text
+13 = 00001101
NOT = 11110010
 +1 = 11110011
```

Sprawdzenie: -128+64+32+16+2+1 = -13.

| Kod 8-bit | U2 | Bez znaku |
|---|---:|---:|
| `00000000` | 0 | 0 |
| `01111111` | 127 | 127 |
| `10000000` | -128 | 128 |
| `11110011` | -13 | 243 |
| `11111111` | -1 | 255 |

Dodawanie `5 + (-3)`:

```text
  00000101
+ 11111101
----------
1 00000010  => 2
```

Odrzucamy przeniesienie poza n bitów; dla signed w tym przypadku nie ma overflow. Wzorzec bitowy reprezentuje resztę modulo 2^n, a interpretacja U2 mapuje ją na zakres signed.

### Dopytania

**Jak rozszerzyć -13 z 8 do 16 bitów?** Rozszerzenie znaku: `11111111 11110011`. Wypełnienie zerami zmieniłoby wartość na 243.

**Dlaczego -128 nie ma dodatniego odpowiednika w 8 bitach U2?** Zakres jest asymetryczny. Negacja bitowa z dodaniem 1 dla `10000000` daje ten sam wzorzec modulo 256, ale +128 nie mieści się w signed 8-bit.

**U1 a U2?** U1 koduje minus przez negację bitów i ma dwa zera; U2 dodaje jeszcze jeden, dzięki czemu ma jedno zero.

---

## 23. Przedstaw sposoby zapisu wyrażeń.

### Odpowiedź na egzamin

Wyrażenia można zapisywać w notacji infiksowej (operator między argumentami), prefiksowej, zwanej polską (operator przed argumentami), i postfiksowej, zwanej odwrotną notacją polską ONP/RPN (operator za argumentami). Przy ustalonej liczbie argumentów operatorów prefiks i postfiks nie potrzebują nawiasów do określenia struktury. Zapis infiksowy zwykle wymaga reguł priorytetu, łączności i nawiasów.

| Notacja | Przykład `(2+3)*4` | Przykład `2+3*4` |
|---|---|---|
| Infiks | `(2 + 3) * 4` | `2 + 3 * 4` |
| Prefiks | `* + 2 3 4` | `+ 2 * 3 4` |
| Postfiks | `2 3 + 4 *` | `2 3 4 * +` |

Drzewo pierwszego wyrażenia:

```text
      *
     / \
    +   4
   / \
  2   3
```

Preorder daje prefiks, inorder z odpowiednimi nawiasami infiks, postorder postfiks.

### Obliczanie ONP stosem

Dla `8 2 3 + -`: push 8, push 2, push 3, operator + zdejmuje 3 i 2, odkłada 5; operator - zdejmuje 5 jako prawy argument i 8 jako lewy, odkłada 3. Wynik to 3.

```python
def rpn(tokens):
    stack = []
    ops = {"+": lambda a,b: a+b, "-": lambda a,b: a-b,
           "*": lambda a,b: a*b, "/": lambda a,b: a/b}
    for t in tokens:
        if t in ops:
            b = stack.pop()
            a = stack.pop()
            stack.append(ops[t](a,b))
        else:
            stack.append(int(t))
    if len(stack) != 1: raise ValueError("Niepoprawne wyrazenie")
    return stack[0]
```

Czas Θ(n) dla n tokenów przy stałokosztowych operacjach. Stos do O(n). Konwersja infiks → ONP: algorytm shunting-yard Dijkstry ze stosem operatorów, uwzględniający priorytet, łączność i nawiasy.

### Dopytania

**Dlaczego kolejność zdejmowania jest ważna?** Odejmowanie i dzielenie nie są przemienne. Dla `8 2 -` wynik ma wynosić 6, nie -6.

**Ciekawostka:** notacja polska pochodzi od Jana Łukasiewicza. RPN była wykorzystywana m.in. w kalkulatorach HP i językach stosowych takich jak Forth.

---

## 24. Paradygmaty języków programowania – przykłady języków.

### Odpowiedź na egzamin

Paradygmat to ogólny sposób wyrażania obliczeń i organizacji programu. W programowaniu imperatywnym opisujemy kolejne operacje zmieniające stan. Proceduralne grupuje je w podprogramy. Obiektowe organizuje program wokół obiektów łączących dane i zachowanie, z abstrakcją, hermetyzacją, polimorfizmem i często dziedziczeniem. Funkcyjne opiera się na obliczaniu wartości funkcji, preferując czystość i niemutowalność. Logiczne definiuje fakty i reguły, z których system wyprowadza rozwiązania. Deklaratywne określa pożądany wynik bardziej niż sekwencję kroków.

| Paradygmat | Języki / przykłady |
|---|---|
| Imperatywny i proceduralny | C, Pascal |
| Obiektowy | Java, C#, Smalltalk |
| Funkcyjny | Haskell, OCaml, F# |
| Logiczny | Prolog |
| Deklaratywne zapytania | SQL |
| Zdarzeniowy | JavaScript w przeglądarce, GUI w C# |

### Jeden problem: suma kwadratów liczb parzystych

```python
# imperatywnie
result = 0
for x in [1, 2, 3, 4]:
    if x % 2 == 0:
        result += x * x

# styl funkcyjny
result = sum(map(lambda x: x*x, filter(lambda x: x%2 == 0, [1,2,3,4])))
```

```sql
SELECT SUM(x * x) FROM Numbers WHERE x % 2 = 0;
```

W SQL nie określamy, czy silnik ma skanować tabelę, użyć indeksu czy wykonać część operacji równolegle. Optymalizator wybiera plan. Ten sam język może wspierać wiele paradygmatów (Python, C#, JavaScript).

### Dopytania

**Czy OOP wyklucza programowanie imperatywne?** Nie. Typowe metody obiektów zawierają imperatywną logikę.

**Czy funkcyjny = brak zmiennych?** Nie. Można wiązać nazwy z wartościami i korzystać z lokalnych definicji. Kluczowe są funkcje i często ograniczenie mutowalnego stanu.

**Czy deklaratywny oznacza wolniejszy?** Nie. Implementacja może dobrać lepszy algorytm od ręcznie napisanego rozwiązania; zależy od zadania.

---

## 25. Interpretacja programu a kompilacja i wykonanie – wady i zalety.

### Odpowiedź na egzamin

Kompilacja tłumaczy program ze źródłowej reprezentacji na inną, np. kod maszynowy lub bytecode, przed wykonaniem danej części programu. Interpreter wykonuje program na podstawie jego reprezentacji, np. drzewa składniowego albo bytecode'u, bez konieczności wcześniejszego wygenerowania natywnego kodu dla całego programu. Kompilacja AOT sprzyja optymalizacji przed uruchomieniem i może zapewniać szybkie wykonanie, kosztem etapu budowania i zależności binariów od platformy. Interpretacja ułatwia szybkie uruchomienie i przenośność przy dostępności odpowiedniego środowiska, lecz może wiązać się z narzutem wykonania. W praktyce często łączy się obie metody, np. w JVM i .NET.

```text
C:       source -> kompilator -> obiekty -> linker -> kod natywny -> CPU
CPython: source -> bytecode -> maszyna wirtualna interpretuje bytecode
Java:    source -> javac -> bytecode JVM -> interpreter/JIT -> CPU
C#:      source -> CIL -> runtime .NET -> JIT lub AOT -> CPU
```

| Cecha | AOT do kodu natywnego | Interpretacja / VM |
|---|---|---|
| Czas przed uruchomieniem | Może być dłuższy (build) | Często krótki |
| Czas wykonania | Zwykle niski narzut instrukcji | Może wymagać dodatkowego dispatchu |
| Przenośność | Binarne pliki zależą od ABI/ISA | Reprezentacja może być przenośna z właściwym runtime |
| Optymalizacja | Analiza przed wykonaniem | JIT może wykorzystywać profile z wykonania |
| Diagnostyka | Część błędów przed startem | Część podczas wykonania; zależy także od typowania |

### Dopytania

**Czy Python nie jest kompilowany?** CPython zwykle kompiluje kod źródłowy do bytecode'u, który wykonuje maszyna wirtualna. Inne implementacje mogą stosować JIT. Klasyfikujemy implementację, nie sam język.

**Czym różni się JIT od AOT?** JIT generuje kod podczas działania, np. dla często wykonywanych metod. AOT robi to wcześniej. JIT może korzystać z profili, ale wymaga czasu rozgrzewki.

**Czy kompilator zawsze wykryje wszystkie błędy?** Nie. Nie może ogólnie rozstrzygnąć wszystkich własności semantycznych dowolnego programu (zob. pytanie 27).

---

## 26. Co to jest rząd złożoności obliczeniowej? Podaj przykłady.

### Odpowiedź na egzamin

Rząd złożoności opisuje asymptotyczne tempo wzrostu kosztu obliczeń w zależności od rozmiaru wejścia n. Kosztem może być czas, liczba operacji lub zużycie pamięci. Pomija się stałe mnożniki i składniki niższego rzędu. Big O oznacza asymptotyczne ograniczenie górne, Ω dolne, a Θ ograniczenie obustronne, czyli ścisły rząd wzrostu. Złożoność należy podawać dla określonego przypadku (najgorszego, najlepszego, oczekiwanego lub amortyzowanego) oraz modelu kosztu.

Formalnie dla nieujemnych funkcji f i g:

- f(n) = O(g(n)), gdy istnieją c>0, n₀ takie, że f(n) ≤ c g(n) dla każdego n≥n₀.
- f(n) = Ω(g(n)), gdy istnieją c>0, n₀ takie, że f(n) ≥ c g(n) dla każdego n≥n₀.
- f(n) = Θ(g(n)), gdy oba powyższe ograniczenia zachodzą.

Przykładowo 3n²+20n+5 = Θ(n²), ale także O(n³). O(n³) jest prawdziwym, lecz mniej dokładnym ograniczeniem.

| Rząd | Przykład | Liczba jednostek dla n=1024 (orientacyjnie) |
|---|---|---:|
| Θ(1) | Dostęp do elementu tablicy | 1 |
| Θ(log n) | Binary search (najgorszy przypadek) | 10 |
| Θ(n) | Skanowanie całej tablicy | 1024 |
| Θ(n log n) | Mergesort | 10240 |
| Θ(n²) | Przejście przez wszystkie uporządkowane pary | 1048576 |
| Θ(2^n) | Enumeracja wszystkich podzbiorów | ok. 1,8 × 10^308 |
| Θ(n!) | Generowanie wszystkich permutacji jako osobnych wyników ma co najmniej taki koszt | astronomiczna |

```python
for i in range(n):
    for j in range(i):
        work()  # zakładamy Θ(1)
```

Liczba wykonań = 0+1+...+(n-1) = n(n-1)/2 = Θ(n²). Dwie kolejne pętle po n iteracji to Θ(n), nie Θ(n²).

### Dopytania

**Czy O oznacza najgorszy przypadek?** Nie. O oznacza ograniczenie górne dowolnie zdefiniowanej funkcji kosztu. Można opisać O dla przypadku średniego, najgorszego itd.

**Co to złożoność amortyzowana?** Górny koszt na operację w całym ciągu operacji. Np. dopisanie do dynamicznej tablicy może czasem kosztować Θ(n) przy realokacji, ale amortyzowany koszt wynosi Θ(1) przy geometrycznym zwiększaniu pojemności.

**Czy algorytm liniowy zawsze jest szybszy niż kwadratowy?** Nie dla dowolnego n. Stałe, pamięć, lokalność i rozmiar wejścia wpływają na czas praktyczny.

---

## 27. Co to są problemy nierozstrzygalne? Podaj przykłady.

### Odpowiedź na egzamin

Problem decyzyjny jest nierozstrzygalny, jeżeli nie istnieje algorytm, który dla każdego dopuszczalnego wejścia kończy działanie i zwraca poprawną odpowiedź tak lub nie. Klasyczny przykład to problem stopu: czy dowolny program P zakończy działanie dla wejścia x? Innymi przykładami są problem odpowiedniości Posta oraz ogólny problem równoważności maszyn Turinga. Nierozstrzygalność jest silniejsza niż wysoka złożoność: nie chodzi o czas trwania, lecz o brak uniwersalnej procedury decyzyjnej.

### Dowód problemu stopu przez sprzeczność

Załóżmy istnienie `H(P, x)`, które zawsze poprawnie rozstrzyga, czy P zakończy się na x. Konstruujemy program D:

```text
D(P):
    jeśli H(P, P) mówi, że P(P) się zatrzyma:
        wykonuj pętlę w nieskończoność
    w przeciwnym wypadku:
        zakończ działanie
```

Co się dzieje dla D(D)?

- Jeżeli H(D,D) mówi „zatrzyma się”, D(D) zapętla się.
- Jeżeli H(D,D) mówi „nie zatrzyma się”, D(D) kończy się.

W obu przypadkach H się myli. Sprzeczność dowodzi, że taki algorytm H nie istnieje. Zakładamy model pozwalający reprezentować programy jako dane i symulować ich wykonanie.

### Rozstrzygalność i półrozstrzygalność

Problem stopu jest rozpoznawalny: można symulować P(x) i odpowiedzieć TAK, jeśli się zatrzyma. Dla przypadku NIE symulacja może nigdy nie skończyć się. Nie jest to algorytm rozstrzygający. Przykłady problemów nierozstrzygalnych:

- czy dwie dowolne maszyny Turinga akceptują ten sam język;
- czy dowolna maszyna Turinga akceptuje jakiekolwiek słowo;
- problem odpowiedniości Posta (czy istnieje niepusty ciąg indeksów, dla którego konkatenacje obu stron par są identyczne).

### Dopytania

**Czy P vs NP jest problemem nierozstrzygalnym?** Nie wiadomo, czy P=NP; nie należy utożsamiać otwartego pytania matematycznego z nierozstrzygalnością. Wszystkie problemy decyzyjne z NP są rozstrzygalne.

**Czy da się wykrywać nieskończone pętle w praktyce?** Można dla niektórych programów, np. przez analizę statyczną, dowód terminacji lub ograniczenie czasu. Nie istnieje metoda bezbłędna dla wszystkich dowolnych programów w modelu Turinga.

**Ciekawostka:** twierdzenie Rice'a mówi, że każda nietrywialna własność semantyczna funkcji obliczanych przez programy (w odpowiednim formalnym modelu) jest nierozstrzygalna. Nie dotyczy automatycznie każdej własności syntaktycznej kodu.

---

## 28. Przedstaw bloki funkcjonalne prostego komputera.

### Odpowiedź na egzamin

Prosty komputer w modelu von Neumanna zawiera procesor, pamięć przechowującą instrukcje i dane, urządzenia wejścia/wyjścia oraz magistrale komunikacyjne. Procesor obejmuje jednostkę sterującą, jednostkę arytmetyczno-logiczną ALU i rejestry. Jednostka sterująca pobiera i dekoduje instrukcje, ALU wykonuje operacje arytmetyczne i logiczne, rejestry przechowują bieżący stan, a pamięć oraz I/O dostarczają dane i odbierają wyniki.

```mermaid
flowchart TD
  subgraph CPU[Procesor]
    CU[Jednostka sterujaca]
    REG[Rejestry: PC, SP, IR, ogolne]
    ALU[ALU]
    CU --> REG
    CU --> ALU
    REG <--> ALU
  end
  CPU <--> BUS[Magistrale: adresowa / danych / sterujaca]
  BUS <--> MEM[Pamiec operacyjna: kod i dane]
  BUS <--> IO[Kontrolery wejscia i wyjscia]
  IO <--> DEV[Urzadzenia peryferyjne]
```

### Cykl rozkazowy fetch–decode–execute

1. PC (program counter) wskazuje adres kolejnej instrukcji.
2. Procesor pobiera ją z pamięci (w modelu dydaktycznym do IR, instruction register).
3. Dekoduje opcode, argumenty i tryby adresowania.
4. Pobiera operandy; ALU lub inna jednostka wykonuje operację.
5. Zapisuje wynik i aktualizuje stan/flagę/PC. Skok może zmienić PC na adres niekolejny.

Przykład abstrakcyjnego asemblera:

```asm
LOAD R1, [100]  ; odczyt danych z pamięci
ADD  R1, R2     ; ALU: R1 = R1 + R2
STORE [104], R1 ; zapis wyniku
```

Magistrala adresowa wskazuje lokalizację, danych przenosi wartości, sterująca sygnalizuje rodzaj operacji i synchronizację. Współczesne systemy używają też połączeń punkt-punkt i złożonych interconnectów.

### Dopytania i ciekawostki

**Von Neumann a Harvard?** Von Neumann używa wspólnej przestrzeni instrukcji i danych; Harvard rozdziela je, często także fizyczne magistrale. Współczesne procesory mogą mieć rozdzielne cache instrukcji i danych, przy wspólnej pamięci głównej.

**Co to wąskie gardło von Neumanna?** Ograniczona przepustowość i opóźnienie transferu między procesorem a pamięcią. Cache, prefetching i lokalność danych pomagają ograniczać problem.

**Czy jeden cykl zegara oznacza jedną instrukcję?** Nie. Potokowanie i wykonanie superskalarne umożliwiają nakładanie operacji, a niektóre instrukcje zajmują wiele cykli.

**Co to DMA?** Mechanizm przesyłania danych między urządzeniami a pamięcią z ograniczonym bezpośrednim udziałem CPU. Procesor konfiguruje transfer i może otrzymać przerwanie po jego zakończeniu.

---

## Powtórka przekrojowa

1. Zapisz gramatykę liczby dziesiętnej z opcjonalną częścią ułamkową.
2. Wyjaśnij różnicę między kodem punktu Unicode a bajtami UTF-8.
3. Przelicz -37 na 8-bit U2. Odpowiedź: `11011011`.
4. Oblicz CF i OF dla 8-bitowego dodawania `01111111 + 00000001`. Odpowiedź: CF=0, OF=1.
5. Zamień `(8-2)/(1+2)` na ONP. Odpowiedź: `8 2 - 1 2 + /`.
6. Wyjaśnij, dlaczego modyfikacja listy w Pythonie nie jest dowodem call by reference.
7. Udowodnij poprawność factorial przez indukcję i omów jego stos.
8. Wyjaśnij, dlaczego timeout nie rozwiązuje problemu stopu.
9. Rozróżnij typowanie, kompilację i paradygmat jako niezależne osie.

## Źródła do pogłębienia

- [RFC 3629 – UTF-8](https://www.rfc-editor.org/rfc/rfc3629.html)
- [Python — model wykonania](https://docs.python.org/3/reference/executionmodel.html)
- [C# — parametry metod](https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/keywords/method-parameters)
- Klasyczne podręczniki: Sipser, *Introduction to the Theory of Computation*; Patterson i Hennessy, *Computer Organization and Design*.
