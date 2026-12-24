function nk = read_ellipsometry_export(infile)
%READ_ELLIPSOMETRY_EXPORT  n, k and reflectance from an ellipsometry export.
%   nk = read_ellipsometry_export(infile) reads a .csv, .xlsx or .xls file that has
%     - wavelength (nm, um or angstrom) or photon energy (eV), and
%     - eps1 and eps2, or n and k.
%   Columns are found by their header, in upper or lower case. The unit is read from
%   the header, for example "Wavelength (um)". Without a unit, nm or eV is assumed.
%
%   nk is a table sorted by wavelength with the columns lambda_nm, E_eV, n, k and R.
%   R is the normal-incidence reflectance of one surface in air.

hc_eVnm = 1239.841984;   % eV*nm

T = readtable(infile, 'VariableNamingRule', 'preserve');
headers = T.Properties.VariableNames;
if ~isempty(T.Properties.VariableDescriptions)
    headers = T.Properties.VariableDescriptions;   % original text when MATLAB renamed a repeated header
end

% Lower case first, then only letters and digits: "Wavelength (nm)" becomes "wavelengthnm"
names = lower(headers);
names = replace(names, {char(181), char(956), char(229)}, {'u', 'u', 'a'});   % micro sign, Greek mu, angstrom sign
names = regexprep(names, '[^a-z0-9]', '');

% Axis: wavelength in nm, um or angstrom, or photon energy in eV
iNm = findcol(names, {'lambda','lambdanm','wavelength','wavelengthnm','nm'});
iUm = findcol(names, {'lambdaum','wavelengthum','wavelengthmicron','wavelengthmicrons','um'});
iA  = findcol(names, {'lambdaa','lambdaangstrom','wavelengtha','wavelengthangstrom','wavelengthangstroms'});
iE  = findcol(names, {'e','ev','eev','energy','energyev','photonenergy','photonenergyev'});
if ~isempty(iNm)
    lambda_nm = T{:, iNm};
elseif ~isempty(iUm)
    lambda_nm = 1000 * T{:, iUm};
elseif ~isempty(iA)
    lambda_nm = T{:, iA} / 10;
elseif ~isempty(iE)
    lambda_nm = hc_eVnm ./ T{:, iE};
else
    error('read_ellipsometry_export:noAxis', ...
          'No wavelength or energy column among: %s', strjoin(headers, ', '));
end
iAxis = [iNm iUm iA iE];                     % the column used is the first of these
noUnit = ismember(names(iAxis(1)), {'lambda','wavelength','e','energy','photonenergy'});
if noUnit && median(lambda_nm, 'omitnan') < 50
    error('read_ellipsometry_export:unit', ...
          'Median wavelength is %.2g nm. Write the unit in the header, for example "Wavelength (um)".', ...
          median(lambda_nm, 'omitnan'));
end

% Data: n and k, or eps1 and eps2
iN    = findcol(names, {'n','refractiveindex','indexn','realn'});
iK    = findcol(names, {'k','extinctioncoefficient','indexk','imagk','extinction'});
iEps1 = findcol(names, {'eps1','epsilon1','e1','varepsilon1','dielectric1','realepsilon'});
iEps2 = findcol(names, {'eps2','epsilon2','e2','varepsilon2','dielectric2','imagepsilon','imepsilon','imaginaryepsilon'});
if ~isempty(iN) && ~isempty(iK)
    n = T{:, iN};
    k = T{:, iK};
elseif ~isempty(iEps1) && ~isempty(iEps2)
    % eps1 + i*eps2 = (n + i*k)^2. MATLAB returns the root with n >= 0, so k has the sign of eps2.
    N = sqrt(complex(T{:, iEps1}, T{:, iEps2}));
    n = real(N);
    k = imag(N);
elseif ~isempty(iN)
    n = T{:, iN};
    k = zeros(size(n));
    warning('read_ellipsometry_export:noK', 'Found n but not k. Setting k = 0.');
else
    error('read_ellipsometry_export:noData', ...
          'No n, or eps1 and eps2, among: %s', strjoin(headers, ', '));
end

E_eV = hc_eVnm ./ lambda_nm;
R = ((n-1).^2 + k.^2) ./ ((n+1).^2 + k.^2);

nk = table(lambda_nm, E_eV, n, k, R);
complete = all(isfinite(nk{:, :}), 2);
gaps = nnz(isfinite(lambda_nm) & ~complete);
if gaps > 0
    warning('read_ellipsometry_export:gaps', 'Left out %d rows with missing values.', gaps);
end
nk = nk(complete, :);                        % also drops empty rows and a row with units
nk = sortrows(nk, 'lambda_nm');
if isempty(nk)
    error('read_ellipsometry_export:empty', 'No rows with numbers in %s', infile);
end
end

function i = findcol(names, wanted)
% Number of the column whose cleaned header is in the wanted list, [] if there is none
i = find(ismember(names, wanted));
if numel(i) > 1
    error('read_ellipsometry_export:repeated', ...
          'Columns %s are all "%s". Keep one of them.', mat2str(i), strjoin(unique(names(i)), '" or "'));
end
end
