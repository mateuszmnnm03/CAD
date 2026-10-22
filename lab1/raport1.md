# Raport z ćwiczenia 1

## Opis ćwiczenia i wprowadzenie

Ćwiczenie polegało na napisaniu funkcji `splines_comp` - przerobieniu funkcji `splines` na wariant z wektorem współczynników i kombinacją liniową.
Następnie należało za jej pomocą dodać kontur na wybranym zdjęciu np. gór. \
Wybrałem poniższe zdjęcie:
![Oryginalne zdjęcie](zdj.jpeg)

## Realizacja

### Modyfikacja funkcji

Do danej funkcji splines dodałem nastepujące linijki kodu:

Sprawdzenie, czy rozmiar podanego coef vectora się zgadza:

```matlab
if size(coef_vector, 2) ~= nr
    return
end
```

\
Wyliczenie kombinacji liniowej:

```matlab
y = zeros(size(x));
for i = 1:nr
    y = y + coef_vector(i) .* compute_spline(knot_vector, p, i, x);
end
```

### Dobór parametrów

Następnie, metodą prób i błędów, modyfikowałem parametry wprowadzanego spline'a i coef vectora tak, aby otrzymać kontur gór. Końcowo parametry wyszły następujące:

```matlab
K = [0 0 0 0 48 130 290 635 670 1050 1108 1200 1300 1450 1770 1840 2050 2050 2050 2050];
splines_comp(1000, K, [1250 1200 1200 1180 1130 990 850 600 650 720 720 780 760 810 840 840]);
```

## Wynik

Po dobraniu parametrów krzywa, ze zdjęciem, wygląda następująco:
![Kontur krajobrazu](zdj2.png)

I sam wykres:
![Wykres](wykres.png)
