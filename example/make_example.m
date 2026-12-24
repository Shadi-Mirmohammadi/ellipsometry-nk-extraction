%% Synthetic example: write two exports, read them back, plot n, k and R
% No measured data is used. Both files hold the dielectric function (e1, e2),
% one against wavelength and one against photon energy.
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here));

%% Fused silica, Sellmeier equation at 20 C
% I. H. Malitson, J. Opt. Soc. Am. 55, 1205 (1965), valid from 0.21 to 3.71 um
lambda = (210:5:1000)';                         % nm
L2 = (lambda/1000).^2;                          % um^2
eps_silica = 1 + 0.6961663*L2./(L2 - 0.0684043^2) ...
               + 0.4079426*L2./(L2 - 0.1162414^2) ...
               + 0.8974794*L2./(L2 - 9.896161^2);
writetable(table(lambda, round(eps_silica, 6), zeros(size(lambda)), ...
           'VariableNames', {'Wavelength (nm)','e1','e2'}), fullfile(here, 'synthetic_fused_silica.csv'));

%% One absorption band, Lorentz oscillator with round numbers
E = (1.25:0.05:5.9)';                           % eV
eps_band = 2 + 8 ./ (16 - E.^2 - 0.5i*E);       % center 4 eV, width 0.5 eV
writetable(table(E, round(real(eps_band), 6), round(imag(eps_band), 6), ...
           'VariableNames', {'Photon Energy (eV)','e1','e2'}), fullfile(here, 'synthetic_absorption_band.csv'));

%% Read both files back
nk = {read_ellipsometry_export(fullfile(here, 'synthetic_fused_silica.csv')), ...
      read_ellipsometry_export(fullfile(here, 'synthetic_absorption_band.csv'))};
fprintf('Fused silica at 587.6 nm: n = %.4f, R = %.2f %%\n', ...
        interp1(nk{1}.lambda_nm, nk{1}.n, 587.6), 100*interp1(nk{1}.lambda_nm, nk{1}.R, 587.6));

%% Plot: lines are read from the files, circles come straight from the formulas
x = {lambda, 1239.841984 ./ E};
N = {sqrt(eps_silica), sqrt(eps_band)};         % complex index n + ik
color = {'#257de0', '#f47230'};
column = {'n', 'k', 'R'};
label  = {'Refractive index n', 'Extinction coefficient k', 'Reflectance R (one surface)'};
fig = figure('Position', [100 100 900 340]);
if exist('theme', 'file'), theme(fig, 'light'); end      % R2025a and later follow the dark mode of the computer
t = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for j = 1:3
    nexttile
    hold on
    for m = 1:2
        formula = {real(N{m}), imag(N{m}), abs((N{m}-1)./(N{m}+1)).^2};
        line(m) = plot(nk{m}.lambda_nm, nk{m}.(column{j}), 'Color', color{m}, 'LineWidth', 1.8); %#ok<SAGROW>
        dots = plot(x{m}(1:6:end), formula{j}(1:6:end), 'ko', 'MarkerSize', 3.5);
    end
    ylabel(label{j})
    xlim([200 1000])
    grid on
    box on
end
xlabel(t, 'Wavelength (nm)')
title(t, 'n, k and R read from two synthetic exports')
lg = legend([line dots], {'fused silica (Malitson 1965)', 'one absorption band at 4 eV', 'formula'}, ...
            'Orientation', 'horizontal');
lg.Layout.Tile = 'south';
exportgraphics(fig, fullfile(here, 'example_nk.png'), 'Resolution', 180);
