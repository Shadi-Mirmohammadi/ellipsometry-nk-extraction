%% Extract n and k from an ellipsometry export
% Run this script (F5) and pick the export file when asked.
% It saves nk_extracted.csv and nk_extracted.xlsx in the current folder and plots
% n, k and the normal-incidence reflectance R against wavelength and photon energy.
% To get the table in another script: nk = read_ellipsometry_export('export.csv');

[file, folder] = uigetfile({'*.xlsx;*.xls;*.csv','Ellipsometry export (*.xlsx, *.csv)'}, ...
                           'Select ellipsometry export');
if isequal(file, 0)
    error('No file selected.');
end

nk = read_ellipsometry_export(fullfile(folder, file));
fprintf('%s: %d points from %.0f to %.0f nm\n', file, height(nk), min(nk.lambda_nm), max(nk.lambda_nm));
fprintf('n %.3f to %.3f, k %.3g to %.3g\n', min(nk.n), max(nk.n), min(nk.k), max(nk.k));

%% Save
writetable(nk, 'nk_extracted.csv');
writetable(nk, 'nk_extracted.xlsx', 'WriteMode', 'replacefile');   % the default keeps old rows below a shorter table
fprintf('Saved nk_extracted.csv and nk_extracted.xlsx in %s\n', pwd);

%% Plot
x = {nk.lambda_nm, nk.E_eV};
y = {nk.n, nk.k, nk.R};
xname = {'Wavelength (nm)', 'Photon energy (eV)'};
yname = {'n', 'k', 'R, one surface'};
figure('Name', file);
tiledlayout(2, 3);
for i = 1:2
    for j = 1:3
        nexttile
        plot(x{i}, y{j}, 'LineWidth', 1.5)
        grid on
        xlabel(xname{i})
        ylabel(yname{j})
    end
end
