% Uruchom po wykonaniu heat_time.m w tym samym folderze.
files = dir(fullfile('wyniki_lab5','klatki','frame_*.png'));
fprintf('Znaleziono klatek: %d\n', numel(files));
assert(numel(files)>=100, 'Brak wymaganych 100 klatek.');
for k=1:numel(files)
    I = imread(fullfile(files(k).folder, files(k).name));
    assert(all(I(1,:)==0) && all(I(end,:)==0) && ...
       all(I(:,1)==0) && all(I(:,end)==0), ...
       'Niezerowy brzeg w pliku: %s', files(k).name);
end
assert(isfile(fullfile('wyniki_lab5','dyfuzja.gif')), 'Brak GIF.');
assert(isfile(fullfile('wyniki_lab5','dyfuzja.mp4')) || ...
    isfile(fullfile('wyniki_lab5','dyfuzja.avi')), 'Brak filmu MP4/AVI.');
disp('OK: klatki, brzegi i pliki animacji.');
