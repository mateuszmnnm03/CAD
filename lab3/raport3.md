# Raport z ćwiczenia 3

## Opis ćwiczenia i wprowadzenie

Ćwiczenie polegało na napisaniu funkcji `spline2D_comp` - przerobieniu funkcji `spline2D` na wariant z macierzą współczynników. Następnie należało za jej pomocą narysować trójwymiarowy labirynt.

## Realizacja

### Modyfikacja funkcji

Do danej funkcji `spline2D` dodałem następujące fragmenty kodu:

Sprawdzenie, czy rozmiar macierzy współczynników się zgadza:

```matlab
if ~isequal(size(coeffs), [nrx, nry])
    error('Poorly constructed coeffs matrix');
end
```

Obliczenie kombinacji liniowej funkcji bazowych:

```matlab
Z = zeros(size(X));
for i = 1:nrx
    vx = compute_spline(knot_vectorx, px, i, X);
    for j = 1:nry
        if coeffs(i,j) == 0
            continue;
        end
        vy = compute_spline(knot_vectory, py, j, Y);
        Z = Z + coeffs(i,j) .* vx .* vy;
    end
end
surf(X, Y, Z);
```

### Dobór współczynników

Następnie wykorzystałem macierz `maze`, w której 1 oznacza ścianę, a 0 przejście. Żeby ściany były wyraźniejsze, powieliłem komórki macierzy:

```matlab
coeffs = kron(maze, ones(2));
```

Wektory węzłów zostały dobrane dla funkcji B-spline stopnia 1:

```matlab
knot_vectorx = [0 0 1:nrx-2 nrx-1 nrx-1];
knot_vectory = [0 0 1:nry-2 nry-1 nry-1];
```

## Wynik

Otrzymany labirynt wygląda następująco:

![Trójwymiarowy labirynt](labirynt_podglad.png)
