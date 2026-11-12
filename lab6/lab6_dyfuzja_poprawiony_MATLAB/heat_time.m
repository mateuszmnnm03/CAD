%% Zadanie 5: dyfuzja bitmapy z użyciem B-splajnów
% Zmodyfikowano oryginalny kod heat_time.m z ćwiczeń.
% MATLAB R2017b+ (skrypt z lokalnymi funkcjami); bez Image Processing Toolbox.
% Uruchom po ustawieniu INPUT na swoją bitmapę.
clear; clc; close all;

%% Parametry (zmieniaj tutaj)
INPUT = 'bitmapa_testowa.png';   % ZMIEN na np. 'zdj.jpg' (wlasna bitmapa)
N_ELEMENTS = 16;                 % liczba elementów w każdej osi
P = 2;                           % stopień funkcji B-spline
DT = 0.0001;                     % krok czasowy; dla siatki 32x32 użyj np. 0.00002
THETA = 0;                       % 0 = Euler jawny, 1/2 = Crank-Nicolson, 1 = Euler niejawny
K = 100;                         % liczba klatek i kroków czasowych (min. 100)
MARGIN = 0.15;                   % margines dla bitmapy w domenie [0,1]^2
FRAME_SIZE = 256;                % rozdzielczość klatek wynikowych
FPS = 20;                       % liczba klatek/s w filmie
OUT_DIR = 'wyniki_lab5';
SAVE_3D_STEPS = [0, 25, 50, 75, 100];

assert(isfile(INPUT), 'Brak bitmapy: %s. Ustaw INPUT na istniejący plik.', INPUT);
assert(K >= 100 && K == floor(K), 'K musi być liczbą całkowitą >= 100.');
assert(N_ELEMENTS >= 2 && P >= 1 && DT > 0, 'Niepoprawne parametry siatki lub kroku.');
assert(MARGIN > 0 && MARGIN < 0.5, 'MARGIN powinien być z przedziału (0,0.5).');
assert(any(THETA == [0 0.5 1]), 'THETA musi wynosić 0, 0.5 lub 1.');

if ~exist(OUT_DIR, 'dir'), mkdir(OUT_DIR); end
FRAMES_DIR = fullfile(OUT_DIR, 'klatki');
PLOTS_DIR = fullfile(OUT_DIR, 'wykresy_3d');
if ~exist(FRAMES_DIR, 'dir'), mkdir(FRAMES_DIR); end
if ~exist(PLOTS_DIR, 'dir'), mkdir(PLOTS_DIR); end

%% Bitmapa jako warunek początkowy u(x,y,0)
% Skalarna temperatura => przeliczamy RGB na jasność [0,1].
% MARGIN gwarantuje czarny obszar przy granicach domeny.
source = load_bitmap_gray(INPUT);
init_state = @(xy) bitmap_initial(xy, source, MARGIN);
imwrite(uint8(round(255*source)), fullfile(OUT_DIR, 'bitmapa_wejsciowa_gray.png'));

%% B-splajny stopnia P na N_ELEMENTS x N_ELEMENTS elementów
knot = simple_knot(N_ELEMENTS, P);
p = degree_from_knot(knot);
qorder = p + 1;
points = linspace(0, 1, max(knot)+1);
bx = basis1d(p, points, knot);
by = basis1d(p, points, knot);
nx = number_of_dofs(bx);
ny = number_of_dofs(by);
n = nx * ny;
idx = @(dof) linear_index(dof, bx, by);

%% Złóż RAZ macierz masy M i macierz sztywności S
% M_ij = integral B_i*B_j, S_ij = integral grad(B_i)*grad(B_j).
Mass = sparse(n, n);
Stiff = sparse(n, n);
fprintf('Składanie macierzy dla %d elementów, %d stopni swobody...\n', ...
    N_ELEMENTS^2, n);
for e = elements(bx, by)
    J = jacobian2d(e, bx, by);
    for q = quad_data2d(e, qorder, bx, by)
        basis = basis_evaluator2d(q.x, bx, by);
        local_dofs = dofs_on_element2d(e, bx, by);
        for i = local_dofs
            [vi, dvi] = basis(i);
            ii = idx(i);
            for j = local_dofs
                [vj, dvj] = basis(j);
                jj = idx(j);
                weight = q.w * J;
                Mass(ii,jj) = Mass(ii,jj) + vi*vj*weight;
                Stiff(ii,jj) = Stiff(ii,jj) + dot(dvi,dvj)*weight;
            end
        end
    end
end

%% Schemat theta dla równania u_t = Delta(u), bez źródła
% (M + dt*theta*S) * u_{m+1} = (M - dt*(1-theta)*S) * u_m
A = Mass + DT*THETA*Stiff;
B = Mass - DT*(1-THETA)*Stiff;

%% Jednorodne warunki Dirichleta: u=0 na całym brzegu
fixed_dofs = boundary_dofs2d(bx, by);
fixed_idx = zeros(1, size(fixed_dofs, 2));
for j = 1:size(fixed_dofs,2)
    fixed_idx(j) = idx(fixed_dofs(:,j));
end
fixed_idx = unique(fixed_idx);
A(fixed_idx,:) = 0;
A(sub2ind(size(A), fixed_idx, fixed_idx)) = 1;

%% Projekcja L2 obrazu na przestrzeń B-splajnów (istniejąca funkcja)
u = project2d(init_state, bx, by);
u(fixed_idx) = 0;                  % także w chwili t=0

%% Prekomputacja do szybkiego rysowania wszystkich klatek
xg = linspace(0, 1, FRAME_SIZE);
yg = linspace(0, 1, FRAME_SIZE);
Bx = image_basis_matrix(bx, xg);
By = image_basis_matrix(by, yg);

% Widok stanu początkowego; NIE jest liczony do 100 klatek filmu.
initial = state_to_gray(u, Bx, By);
imwrite(initial, fullfile(OUT_DIR, 'stan_poczatkowy_000.png'));
if any(SAVE_3D_STEPS == 0)
    save_3d_plot(initial, 0, PLOTS_DIR);
end

%% Automatyczne otwarcie pliku filmowego (MP4, ewentualnie AVI)
video_path = fullfile(OUT_DIR, 'dyfuzja.mp4');
try
    video = VideoWriter(video_path, 'MPEG-4');
    video.FrameRate = FPS;
    open(video);
catch ex
    warning('MP4 niedostępne (%s). Próbuję AVI.', ex.message);
    video_path = fullfile(OUT_DIR, 'dyfuzja.avi');
    video = VideoWriter(video_path, 'Motion JPEG AVI');
    video.FrameRate = FPS;
    open(video);
end

% Indexed GIF: paleta szarości 256 kolorów, dopisujemy kolejne klatki.
gif_path = fullfile(OUT_DIR, 'dyfuzja.gif');
cmap = gray(256);

%% Przygotuj faktoryzację stałej macierzy (szybsza symulacja)
try
    solver = decomposition(A, 'lu');
catch
    solver = [];  % zgodność ze starszym MATLAB-em
end

%% Symulacja 100 (lub więcej) kroków, każda klatka oddzielnie
try
    for m = 1:K
        rhs = B * u(:);
        rhs(fixed_idx) = 0;
        if isempty(solver)
            u_next = A \ rhs;
        else
            u_next = solver \ rhs;
        end
        u = reshape(u_next, nx, ny);
        u(fixed_idx) = 0;

        frame_gray = state_to_gray(u, Bx, By);
        png_path = fullfile(FRAMES_DIR, sprintf('frame_%03d.png', m));
        imwrite(frame_gray, png_path);
        writeVideo(video, repmat(frame_gray, [1,1,3]));

        if m == 1
            imwrite(frame_gray, cmap, gif_path, 'gif', ...
                'LoopCount', Inf, 'DelayTime', 1/FPS);
        else
            imwrite(frame_gray, cmap, gif_path, 'gif', ...
                'WriteMode', 'append', 'DelayTime', 1/FPS);
        end
        if any(SAVE_3D_STEPS == m)
            save_3d_plot(frame_gray, m, PLOTS_DIR);
        end
        if mod(m,10) == 0 || m == 1
            fprintf('Krok %d/%d, t=%.5f, temperatura max=%.4f\n', ...
                m, K, m*DT, max(u(:)));
        end
    end
catch ex
    close(video);   % zamknij film nawet przy błędzie
    rethrow(ex);
end
close(video);

fprintf('Gotowe: %d klatek PNG + GIF + film %s\n', K, video_path);
fprintf('Wyniki: %s\n', fullfile(pwd, OUT_DIR));

% Build cartesian product of specified vectors.
% Vector orientation is arbitrary.
%
% Order: first component changes fastest
%
% a1, a2, ... - sequence of n vectors
%
% returns - array of n-columns containing all the combinations of values in aj
function c = cartesian(varargin)
  n = nargin;

  [F{1:n}] = ndgrid(varargin{:});
  for i = n:-1:1
    c(i,:) = F{i}(:);
  end
end

% Create a row vector of size n filled with val
function r = row_of(val, n)
  r = val * ones(1, n);
end


% Index conventions
%------------------
%
% DoFs             - zero-based
% Elements         - zero-based
% Knot elements    - zero-based
% Linear indices   - one-based


% Create an one-dimensional basis object from specified data.
% Performs some simple input validation.
%
% For a standard, clamped B-spline basis first and last elements of the knot vector
% should be repeated (p+1) times.
%
% p       - polynomial order
% points  - increasing sequence of values defining the mesh
% knot    - knot vector containing integer indices of mesh points (starting from 0)
%
% returns - structure describing the basis
function b = basis1d(p, points, knot)
  b.p = p;
  b.points = points;
  b.knot = knot;
end

% Number of basis functions (DoFs) in the 1D basis
function n = number_of_dofs(b)
  n = length(b.knot) - b.p - 1;
end

% Number of elements the domain is subdivided into
function n = number_of_elements(b)
  n = length(b.points) - 1;
end

% Domain point corresponding to i-th element of the knot vector
function x = knot_point(b, i)
  x = b.points(b.knot(i) + 1);
end

% Row vector containing indices of all the DoFs
function idx = dofs1d(b)
  n = number_of_dofs(b);
  idx = 0 : n-1;
end

% Enumerate degrees of freedom in a tensor product of 1D bases
%
% b1, b2, ...  - sequence of n 1D bases
%
% returns - array of indices (n-columns) of basis functions
function idx = dofs(varargin)
  if (nargin == 1)
    idx = dofs1d(varargin{:});
  else
    ranges = cellfun(@(b) dofs1d(b), varargin, 'UniformOutput', false);
    idx = cartesian(ranges{:});
  end
end

% Row vector containing indices of all the elements
function idx = elements1d(b)
  n = number_of_elements(b);
  idx = 0 : n-1;
end

% Enumerate element indices for a tensor product of 1D bases
%
% b1, b2, ...  - sequence of n 1D bases
%
% returns - array of indices (n-columns) of element indices
function idx = elements(varargin)
  if (nargin == 1)
    idx = elements1d(varargin{:});
  else
    ranges = cellfun(@(b) elements1d(b), varargin, 'UniformOutput', false);
    idx = cartesian(ranges{:});
  end
end

% Index of the first DoF that is non-zero over the specified element
function idx = first_dof_on_element(e, b)
  %idx = lookup(b.knot, e) - b.p - 1;
  [~, idx] = histc(e, b.knot);
  idx = idx - b.p - 1;
end

% Row vector containing indices of DoFs that are non-zero over the specified element
%
% e - element index (scalar)
% b - 1D basis
function idx = dofs_on_element1d(e, b)
  a = first_dof_on_element(e, b);
  idx = a : a + b.p;
end

% Row vector containing indices (columns) of DoFs that are non-zero over the specified element
%
% e      - element index (pair)
% bx, by - 1D bases
function idx = dofs_on_element2d(e, bx, by)
  rx = dofs_on_element1d(e(1), bx);
  ry = dofs_on_element1d(e(2), by);
  idx = cartesian(rx, ry);
end

% Compute 1-based, linear index of tensor product DoF.
% Column-major order - first index component changes fastest.
%
% dof           - n-tuple index
% b1, b2,, ...  - sequence of n 1D bases
%
% returns - linearized scalar index
function idx = linear_index(dof, varargin)
  n = length(varargin);

  idx = dof(n);
  for i = n-1 : -1 : 1
    ni = number_of_dofs(varargin{i});
    idx = dof(i) + idx * ni;
  end

  idx = idx + 1;
end

% Assuming clamped B-spline basis, compute the polynomial order based on the knot
function p = degree_from_knot(knot)
  p = find(knot > 0, 1) - 2;
end

% Create a knot without interior repeated nodes
%
% elems - number of elements to subdivide domain into
% p     - polynomial degree
function knot = simple_knot(elems, p)
  pad = ones(1, p);
  knot = [0 * pad, 0:elems, elems * pad];
end


% Spline evaluation functions are based on:
%
%    The NURBS Book, L. Piegl, W. Tiller, Springer 1995


% Find index i such that x lies between points corresponding to knot(i) and knot(i+1)
function span = find_span(x, b)
  low  = b.p + 1;
  high = number_of_dofs(b) + 1;

  if (x >= knot_point(b, high))
    span = high - 1;
  elseif (x <= knot_point(b, low))
    span = low;
  else
    span = floor((low + high) / 2);
    while (x < knot_point(b, span) || x >= knot_point(b, span + 1))
      if (x < knot_point(b, span))
        high = span;
      else
        low = span;
      end
      span = floor((low + high) / 2);
    end
  end
end

% Compute values at point x of (p+1) basis functions that are nonzero over the element
% corresponding to specified span.
%
% span  - span containing x, as computed by function find_span
% x     - point of evaluation
% b     - basis
%
% returns - vector of size (p+1)
function out = evaluate_bspline_basis(span, x, b)
  p = b.p;
  out = zeros(p + 1, 1);
  left = zeros(p, 1);
  right = zeros(p, 1);

  out(1) = 1;
  for j = 1:p
    left(j)  = x - knot_point(b, span + 1 - j);
    right(j) = knot_point(b, span + j) - x;
    saved = 0;

    for r = 1:j
      tmp = out(r) / (right(r) + left(j - r + 1));
      out(r) = saved + right(r) * tmp;
      saved = left(j - r + 1) * tmp;
    end
    out(j + 1) = saved;
  end
end

% Compute values and derivatives of order up to der at point x of (p+1) basis functions
% that are nonzero over the element corresponding to specified span.
%
% span  - span containing x, as computed by function find_span
% x     - point of evaluation
% b     - basis
%
% returns - array of size (p+1) x (der + 1) containing values and derivatives
function out = evaluate_bspline_basis_ders(span, x, b, der)
  p = b.p;
  out = zeros(p + 1, der + 1);
  left = zeros(p, 1);
  right = zeros(p, 1);
  ndu = zeros(p + 1, p + 1);
  a = zeros(2, p + 1);

  ndu(1, 1) = 1;
  for j = 1:p
    left(j)  = x - knot_point(b, span + 1 - j);
    right(j) = knot_point(b, span + j) - x;
    saved = 0;

    for r = 1:j
      ndu(j + 1, r) = right(r) + left(j - r + 1);
      tmp = ndu(r, j) / ndu(j + 1, r);
      ndu(r, j + 1) = saved + right(r) * tmp;
      saved = left(j - r + 1) * tmp;
    end
    ndu(j + 1, j + 1) = saved;
  end

  out(:, 1) = ndu(:, p + 1);

  for r = 0:p
    s1 = 1;
    s2 = 2;
    a(1, 1) = 1;

    for k = 1:der
      d = 0;
      rk = r - k;
      pk = p - k;
      if (r >= k)
        a(s2, 1) = a(s1, 1) / ndu(pk + 2, rk + 1);
        d = a(s2, 1) * ndu(rk + 1, pk + 1);
      end
      j1 = max(-rk, 1);
      if (r - 1 <= pk)
        j2 = k - 1;
      else
        j2 = p - r;
      end
      for j = j1:j2
        a(s2, j + 1) = (a(s1, j + 1) - a(s1, j)) / ndu(pk + 2, rk + j + 1);
        d = d + a(s2, j + 1) * ndu(rk + j + 1, pk + 1);
      end
      if (r <= pk)
        a(s2, k + 1) = -a(s1, k) / ndu(pk + 2, r + 1);
        d = d + a(s2, k + 1) * ndu(r + 1, pk + 1);
      end
      out(r + 1, k + 1) = d;
      t = s1;
      s1 = s2;
      s2 = t;
    end
  end

  r = p;
  for k = 1:der
    for j = 1:p+1
      out(j, k + 1) = out(j, k + 1) * r;
    end
    r = r * (p - k);
  end

end

% Evaluate combination of 2D B-splines at point x
function val = evaluate2d(u, x, bx, by)
  sx = find_span(x(1), bx);
  sy = find_span(x(2), by);

  valsx = evaluate_bspline_basis(sx, x(1), bx);
  valsy = evaluate_bspline_basis(sy, x(2), by);

  offx = sx - bx.p;
  offy = sy - by.p;

  val = 0;
  for i = 0:bx.p
    for j = 0:by.p
      val = val + u(offx + i, offy + j) * valsx(i + 1) * valsy(j + 1);
    end
  end
end

% Compute value and gradient of combination of 1D B-splines at point x
function [val, grad] = evaluate_with_grad2d(u, x, bx, by)
  sx = find_span(x(1), bx);
  sy = find_span(x(2), by);

  valsx = evaluate_bspline_basis_ders(sx, x(1), bx, 1);
  valsy = evaluate_bspline_basis_ders(sy, x(2), by, 1);

  offx = sx - bx.p;
  offy = sy - by.p;

  val = 0;
  grad = [0 0];
  for i = 0:bx.p
    for j = 0:by.p
      c = u(offx + i, offy + j);
      val     = val     + c * valsx(i + 1, 1) * valsy(j + 1, 1);
      grad(1) = grad(1) + c * valsx(i + 1, 2) * valsy(j + 1, 1);
      grad(2) = grad(2) + c * valsx(i + 1, 1) * valsy(j + 1, 2);
    end
  end
end

% Returns a structure containing information about 1D basis functions that can be non-zero at x,
% with the following fields:
%   offset - difference between global DoF numbers and indices into vals array
%   vals   - array of size (p+1) x (der + 1) containing values and derivatives of basis functions at x
function data = eval_local_basis(x, b, ders)
  span = find_span(x, b);
  first = span - b.p - 1;
  data.offset = first - 1;
  data.vals = evaluate_bspline_basis_ders(span, x, b, ders);
end

% Compute value and derivative of specified 1D basis function, given data computed
% by function eval_local_basis
function [v, dv] = eval_dof1d(dof, data, b)
  v = data.vals(dof - data.offset, 1);
  dv = data.vals(dof - data.offset, 2);
end

% Compute value and gradient of specified 2D basis function, given data computed
% by function eval_local_basis
function [v, dv] = eval_dof2d(dof, datax, datay, bx, by)
  [a, da] = eval_dof1d(dof(1), datax, bx);
  [b, db] = eval_dof1d(dof(2), datay, by);
  v = a * b;
  dv = [da * b, a * db];
end

% Creates a wrapper function that takes 2D basis function index as argument and returns
% its value and gradient
function f = basis_evaluator2d(x, bx, by, ders)
  datax = eval_local_basis(x(1), bx, 1);
  datay = eval_local_basis(x(2), by, 1);
  f = @(i) eval_dof2d(i, datax, datay, bx, by);
end


% Value of 1D element mapping jacobian (size of the element)
function a = jacobian1d(e, b)
  a = b.points(e + 2) - b.points(e + 1);
end

% Value of 2D element mapping jacobian (size of the element)
function a = jacobian2d(e, bx, by)
  a = jacobian1d(e(1), bx) * jacobian1d(e(2), by);
end

% Row vector of points of the k-point Gaussian quadrature on [a, b]
function xs = quad_points(a, b, k)
  % Affine mapping [-1, 1] -> [a, b]
  map = @(x) 0.5 * (a * (1 - x) + b * (x + 1));
  switch (k)
    case 1
      xs = [0];
    case 2
      xs = [-0.5773502691896257645, ...
             0.5773502691896257645];
    case 3
      xs = [-0.7745966692414833770, ...
             0,                     ...
             0.7745966692414833770];
    case 4
      xs = [-0.8611363115940525752, ...
            -0.3399810435848562648, ...
             0.3399810435848562648, ...
             0.8611363115940525752];
    case 5
      xs = [-0.9061798459386639928, ...
            -0.5384693101056830910, ...
             0,                     ...
             0.5384693101056830910, ...
             0.9061798459386639928];
  end
  xs = map(xs);
end

% Row vector of weights of the k-point Gaussian quadrature on [a, b]
function ws = quad_weights(k)
  switch (k)
    case 1
      ws = [2];
    case 2
      ws = [1, 1];
    case 3
      ws = [0.55555555555555555556, ...
            0.88888888888888888889, ...
            0.55555555555555555556];
    case 4
      ws = [0.34785484513745385737, ...
            0.65214515486254614263, ...
            0.65214515486254614263, ...
            0.34785484513745385737];
    case 5
      ws = [0.23692688505618908751, ...
            0.47862867049936646804, ...
            0.56888888888888888889, ...
            0.47862867049936646804, ...
            0.23692688505618908751]
  end
  % Gaussian quadrature is defined on [-1, 1], we use [0, 1]
  ws = ws / 2;
end

% Create array of structures containing quadrature data for integrating over 2D element
%
% e      - element index (pair)
% k      - quadrature order
% bx, by - 1D bases
%
% returns - array of structures with fields
%              x - point
%              w - weight
function qs = quad_data2d(e, k, bx, by)
  xs = quad_points(bx.points(e(1) + 1), bx.points(e(1) + 2), k);
  ys = quad_points(by.points(e(2) + 1), by.points(e(2) + 2), k);
  ws = quad_weights(k);

  for i = 1:k
    for j = 1:k
      qs(i, j).x = [xs(i), ys(j)];
      qs(i, j).w = ws(i) * ws(j);
    end
  end
  qs = reshape(qs, 1, []);

end

% Row vector containing indices (columns) of DoFs non-zero on the left edge
function ds = boundary_dofs_left(bx, by)
  ny = number_of_dofs(by);

  ds = [row_of(0, ny); dofs(by)];
end

% Row vector containing indices (columns) of DoFs non-zero on the right edge
function ds = boundary_dofs_right(bx, by)
  nx = number_of_dofs(bx);
  ny = number_of_dofs(by);

  ds = [row_of(nx - 1, ny); dofs(by)];
end

% Row vector containing indices (columns) of DoFs non-zero on the bottom edge
function ds = boundary_dofs_bottom(bx, by)
  nx = number_of_dofs(bx);

  ds = [dofs(bx); row_of(0, nx)];
end

% Row vector containing indices (columns) of DoFs non-zero on the top edge
function ds = boundary_dofs_top(bx, by)
  nx = number_of_dofs(bx);
  ny = number_of_dofs(by);

  ds = [dofs(bx); row_of(ny - 1, nx)];
end

% Row vector containing indices (columns) of DoFs non-zero on some part of the boundary
function ds = boundary_dofs2d(bx, by)
  left   = boundary_dofs_left(bx, by);
  right  = boundary_dofs_right(bx, by);
  bottom = boundary_dofs_bottom(bx, by);
  top    = boundary_dofs_top(bx, by);

  ds = [left, right, top(:,2:end-1), bottom(:,2:end-1)];
end

% Modify matrix and right-hand side to enforce uniform (zero) Dirichlet boundary conditions
%
% M      - matrix
% F      - right-hand side
% dofs   - degrees of freedom to be fixed
% bx, by - 1D bases
%
% returns - modified M and F
function [M, F] = dirichlet_bc_uniform(M, F, dofs, bx, by)
  for d = dofs
    i = linear_index(d, bx, by);
    M(i, :) = 0;
    M(i, i) = 1;
    F(i) = 0;
  end
end


% Evaluate function on a 2D cartesian product grid
%
% f      - function accepting 2D point as a two-element vector
% xs, ys - 1D arrays of coordinates
%
% returns - 2D array of values with (i, j) -> f( xs(j), ys(i) )
%           (this order is compatible with plotting functions)
function vals = evaluate_on_grid(f, xs, ys)
  [X, Y] = meshgrid(xs, ys);
  vals = arrayfun(@(x, y) f([x y]), X, Y);
end

% Subdivide xr and yr into N equal size elements
function [xs, ys] = make_grid(xr, yr, N)
  xs = linspace(xr(1), xr(2), N + 1);
  ys = linspace(yr(1), yr(2), N + 1);
end

% Plot 2D B-spline with coefficients u on a square given as product of xr and yr
%
% u      - matrix of coefficients
% xr, yr - intervals specifying the domain, given as two-element vectors
% N      - number of plot 'pixels' in each direction
% bx, by - 1D bases
%
% Domain given by xr and yr should be contained in the domain of the B-spline bases
function surface_plot_spline(u, xr, yr, N, bx, by)
  [xs, ys] = make_grid(xr, yr, N);
  vals = evaluate_on_grid(@(x) evaluate2d(u, x, bx, by), xs, ys);
  surface_plot_values(vals, xs, ys);
end

% Plot array of values
%
% vals   - 2D array of size [length(ys), length(xs)]
% xs, ys - 1D arrays of coordinates
function surface_plot_values(vals, xs, ys)
  surf(xs, ys, vals);
  xlabel('x');
  ylabel('y');
end


% Compute L2-projection of f onto 2D B-spline space spanned by the tensor product
% of bases bx and by
%
% f      - real-valued function taking two-element vector argument
% bx, by - 1D basis
%
% returns - matrix of coefficients
function u = project2d(f, bx, by)
  nx = number_of_dofs(bx);
  ny = number_of_dofs(by);
  n = nx * ny;
  k = max([bx.p, by.p]) + 1;
  idx = @(dof) linear_index(dof, bx, by);

  M = sparse(n, n);
  F = zeros(n, 1);

  for e = elements(bx, by)
    J = jacobian2d(e, bx, by);
    for q = quad_data2d(e, k, bx, by)
      basis = basis_evaluator2d(q.x, bx, by);

      for i = dofs_on_element2d(e, bx, by)
        v = basis(i);
        for j = dofs_on_element2d(e, bx, by)
          u = basis(j);
          M(idx(i), idx(j)) = M(idx(i), idx(j)) + u * v * q.w * J;
        end

        F(idx(i)) = F(idx(i)) + f(q.x) * v * q.w * J;
      end
    end
  end

  u = reshape(M \ F, nx, ny);
end





%% Funkcje pomocnicze dodane do zadania 5
function bitmap = load_bitmap_gray(path)
    [X, map] = imread(path);
    if ~isempty(map)
        % Plik indeksowany PNG: mapa jest znormalizowana do [0,1].
        if isinteger(X), indices = double(X)+1; else, indices = double(X); end
        indices = max(1, min(size(map,1), indices));
        colors = reshape(map(indices(:), :), [size(X,1),size(X,2),3]);
        bitmap = 0.299*colors(:,:,1) + 0.587*colors(:,:,2) + 0.114*colors(:,:,3);
    else
        data = double(X);
        if isinteger(X)
            data = data / double(intmax(class(X)));
        elseif max(data(:)) > 1
            data = data / max(data(:));
        end
        if size(data,3) >= 3
            bitmap = 0.299*data(:,:,1) + 0.587*data(:,:,2) + 0.114*data(:,:,3);
        else
            bitmap = data(:,:,1);
        end
    end
    bitmap = min(1, max(0, bitmap));
end

function v = bitmap_initial(xy, bitmap, margin)
    % Zmieść CAŁY obraz w środkowej części domeny, zachowując proporcje.
    [height, width] = size(bitmap);
    scale = 1 - 2*margin;
    w = scale * width/max(width, height);
    h = scale * height/max(width, height);
    x0 = (1-w)/2; y0 = (1-h)/2;
    x = xy(1); y = xy(2);
    if x <= x0 || x >= x0+w || y <= y0 || y >= y0+h
        v = 0;
        return;
    end
    col = 1 + (x-x0)/w*(width-1);
    row = 1 + (1-(y-y0)/h)*(height-1);

    % Własna interpolacja biliniowa: bez wymogu Image Processing Toolbox.
    c0 = floor(col); r0 = floor(row);
    c0 = max(1, min(width, c0));
    r0 = max(1, min(height, r0));
    c1 = min(width, c0+1); r1 = min(height, r0+1);
    a = col-c0; b = row-r0;
    v = (1-a)*(1-b)*bitmap(r0,c0) + a*(1-b)*bitmap(r0,c1) ...
      + (1-a)*b*bitmap(r1,c0) + a*b*bitmap(r1,c1);
end

function V = image_basis_matrix(b, coords)
    % B-splajny w każdym pikselu liczymy raz na początku.
    V = zeros(numel(coords), number_of_dofs(b));
    for k = 1:numel(coords)
        span = find_span(coords(k), b);
        values = evaluate_bspline_basis(span, coords(k), b);
        V(k, span-b.p:span) = values(:)';
    end
end

function frame_gray = state_to_gray(u, Bx, By)
    % Wiersze = oś Y (od góry); kolumny = oś X.
    values = (Bx * u * By')';
    values = flipud(values);
    values = max(0, min(1, values));
    frame_gray = uint8(round(255*values));
    frame_gray([1 end],:) = 0;
    frame_gray(:,[1 end]) = 0;
end

function save_3d_plot(frame_gray, step, out_dir)
    z = double(flipud(frame_gray(1:4:end, 1:4:end))) / 255;
    [h,w] = size(z);
    xs = linspace(0,1,w);
    ys = linspace(0,1,h);
    fig = figure('Visible','off','Color','w');
    surf(xs,ys,z,'EdgeColor','none');
    xlabel('x'); ylabel('y'); zlabel('Temperatura');
    title(sprintf('Dyfuzja: krok %d', step));
    zlim([0 1]); caxis([0 1]);
    colormap(parula); colorbar;
    view(45,30);
    saveas(fig, fullfile(out_dir, sprintf('teren_%03d.png',step)));
    close(fig);
end
