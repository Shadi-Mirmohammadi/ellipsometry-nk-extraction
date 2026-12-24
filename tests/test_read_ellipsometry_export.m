function tests = test_read_ellipsometry_export
% Run with: runtests('tests')
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(root));
testCase.TestData.example = fullfile(root, 'example');
end

function setup(testCase)
testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);   % temporary folder for the files below
end

function test_values_by_hand(testCase)
% eps = (n + ik)^2 with whole numbers: 2.25 = 1.5^2, 3+4i = (2+i)^2, -3+4i = (1+2i)^2, -4 = (2i)^2
nk = read_text('lambda_nm,eps1,eps2', [500 2.25 0; 600 3 4; 700 -3 4; 800 -4 0]);
verifyEqual(testCase, nk.n, [1.5; 2; 1; 0], 'AbsTol', 1e-12);
verifyEqual(testCase, nk.k, [0; 1; 2; 2], 'AbsTol', 1e-12);
verifyEqual(testCase, nk.R, [0.04; 0.2; 0.5; 1], 'AbsTol', 1e-12);      % glass 4 %, lossless metal 100 %
verifyEqual(testCase, nk.E_eV(1), 2.47968, 'AbsTol', 1e-5);
end

function test_fused_silica_against_data_sheet(testCase)
% Index at the C, d and F lines from the Corning HPFS 7980 data sheet, not used to make the file
nk = read_ellipsometry_export(fullfile(testCase.TestData.example, 'synthetic_fused_silica.csv'));
n = interp1(nk.lambda_nm, nk.n, [656.27 587.56 486.13]);
verifyEqual(testCase, n, [1.456370 1.458467 1.463132], 'AbsTol', 2e-5);
verifyEqual(testCase, nk.k, zeros(height(nk), 1));
end

function test_round_trip_with_absorption(testCase)
file = fullfile(testCase.TestData.example, 'synthetic_absorption_band.csv');
in = sortrows(readtable(file, 'VariableNamingRule', 'preserve'), 1, 'descend');   % energy down = wavelength up
nk = read_ellipsometry_export(file);
eps = (nk.n + 1i*nk.k).^2;
verifyEqual(testCase, real(eps), in.e1, 'AbsTol', 1e-9);
verifyEqual(testCase, imag(eps), in.e2, 'AbsTol', 1e-9);
verifyGreaterThanOrEqual(testCase, nk.k, 0);
verifyEqual(testCase, nk.E_eV, in{:, 1}, 'AbsTol', 1e-12);
verifyTrue(testCase, issorted(nk.lambda_nm));
end

function test_headers_and_units(testCase)
% The same two points, 400 nm (n = 2, k = 1) and 800 nm (n = 1.5, k = 0), written in different ways
E = 1239.841984 ./ [400; 800];
nk = [2 1; 1.5 0];
e  = [3 4; 2.25 0];
cases = {'lambda_nm,n,k',              [[400; 800], nk]
         'Wavelength (nm),N,K',        [[400; 800], nk]
         'Lambda,Eps1,Eps2',           [[400; 800], e]
         'Wavelength (um),n,k',        [[0.4; 0.8], nk]
         ['Wavelength (' 181 'm),n,k'], [[0.4; 0.8], nk]
         'Wavelength (Angstrom),n,k',  [[4000; 8000], nk]
         ['Wavelength (' 197 '),n,k'], [[4000; 8000], nk]
         'Energy (eV),E1,E2',          [E, e]
         'E (eV),n,k',                 [flip(E), flip(nk)]
         'Point,Angle,Wavelength (nm),n,k', [[1; 2], [70; 70], [400; 800], nk]
         'lambda_nm,n,eps1,eps2',      [[400; 800], nk(:, 1), e]};
for i = 1:size(cases, 1)
    out = read_text(cases{i, 1}, cases{i, 2});
    verifyEqual(testCase, out{:, {'lambda_nm','n','k'}}, [400 2 1; 800 1.5 0], 'AbsTol', 1e-9, cases{i, 1});
end
end

function test_n_without_k(testCase)
nk = verifyWarning(testCase, @() read_text('lambda_nm,n', [500 1.5; 600 1.4]), 'read_ellipsometry_export:noK');
verifyEqual(testCase, nk.k, [0; 0]);
end

function test_gaps_are_reported(testCase)
nk = verifyWarning(testCase, @() read_text('lambda_nm,n,k', [500 1.5 0; 600 1.4 NaN; 700 1.4 0]), 'read_ellipsometry_export:gaps');
verifyEqual(testCase, nk.lambda_nm, [500; 700]);
end

function test_extreme_uv_and_negative_eps2(testCase)
nk = read_text('Wavelength (nm),n,k', [13.4 0.9 0.006; 13.5 0.9 0.006]);     % the unit is in the header
verifyEqual(testCase, nk.lambda_nm, [13.4; 13.5]);
nk = read_text('lambda_nm,eps1,eps2', [500 2.25 -0.02]);                      % noise around zero keeps its sign
verifyEqual(testCase, (nk.n + 1i*nk.k)^2, 2.25 - 0.02i, 'AbsTol', 1e-12);
end

function test_unclear_files_stop(testCase)
id = 'read_ellipsometry_export:';
verifyError(testCase, @() read_text('point,n,k', [1 1.5 0; 2 1.4 0]), [id 'noAxis']);
verifyError(testCase, @() read_text('lambda,n,k', [0.5 1.5 0; 0.6 1.4 0]), [id 'unit']);           % um without unit
verifyError(testCase, @() read_text('lambda_nm,n,N,k', [500 1.5 1 0; 600 1.4 1 0]), [id 'repeated']);
verifyError(testCase, @() read_text('nm,n,k,nm,n,k', [500 1.5 0 500 2 1; 600 1.4 0 600 2 1]), [id 'repeated']);
verifyError(testCase, @() read_text('lambda_nm,psi,delta', [500 20 90; 600 21 91]), [id 'noData']);
end

function test_script_replaces_old_results(testCase)
% The file dialog is replaced by a function that returns export.csv from the current folder
writelines(["function [f, p] = uigetfile(varargin)", "f = 'export.csv'; p = pwd;", "end"], 'uigetfile.m');
rehash
visible = get(groot, 'DefaultFigureVisible');
set(groot, 'DefaultFigureVisible', 'off');
restore = onCleanup(@() set(groot, 'DefaultFigureVisible', visible));
long  = [(500:10:900)', repmat([3 4], 41, 1)];
short = [500 3 4; 600 3 4];
for data = {long, short}                              % the short export comes second
    write_text('export.csv', 'Wavelength (nm),e1,e2', data{1});
    evalc('extract_nk_from_ellipsometry');
    close all
end
expected = [500 1239.841984/500 2 1 0.2; 600 1239.841984/600 2 1 0.2];
for name = ["nk_extracted.csv", "nk_extracted.xlsx"]
    out = read_ellipsometry_export(name);
    verifyEqual(testCase, out{:, :}, expected, 'AbsTol', 1e-9, name);
end
end

function nk = read_text(header, data)
write_text('export.csv', header, data);
nk = read_ellipsometry_export('export.csv');
end

function write_text(file, header, data)
writelines([string(header); join(compose('%.12g', data), ',')], file);
end
