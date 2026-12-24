# Ellipsometry Export Reader

[![tests](https://github.com/Shadi-Mirmohammadi/ellipsometry-nk-extraction/actions/workflows/tests.yml/badge.svg)](https://github.com/Shadi-Mirmohammadi/ellipsometry-nk-extraction/actions/workflows/tests.yml)

MATLAB code that reads the optical constants exported from ellipsometry software (ε₁ and ε₂, or n and k) and returns one table with wavelength, photon energy, n, k and the normal-incidence reflectance R. Columns are found by name, so exports with different headers and units give the same table. The fit of Ψ and Δ is done before, in the ellipsometry software (for example J.A. Woollam WVASE).

![n, k and R of two synthetic exports against wavelength](example/example_nk.png)

*Two synthetic exports read by the code: fused silica from the Sellmeier equation of Malitson, J. Opt. Soc. Am. 55, 1205 (1965), and one absorption band with round numbers. Lines are the values read from the files, circles are the formulas.*

## Run the example

In MATLAB, in the folder of this repository:

```matlab
run('example/make_example.m')      % writes both exports, reads them back and makes the figure
runtests('tests')
```

No toolbox is needed. Tested with R2025b.

## Use it on an export

Run `extract_nk_from_ellipsometry` (F5) and pick a `.csv`, `.xlsx` or `.xls` file. It saves `nk_extracted.csv` and `nk_extracted.xlsx` in the current folder, with the columns `lambda_nm`, `E_eV`, `n`, `k` and `R`, and plots n, k and R against wavelength and photon energy.

In another script:

```matlab
nk = read_ellipsometry_export('example/synthetic_fused_silica.csv');
plot(nk.lambda_nm, nk.n)
```

## Headers

Columns are found by name. Upper or lower case, spaces and brackets make no difference.

| Quantity | Examples |
|---|---|
| Wavelength | `Wavelength (nm)`, `lambda_nm`, `Wavelength (um)`, `Wavelength (Angstrom)` |
| Photon energy, if there is no wavelength | `Energy (eV)`, `Photon Energy (eV)`, `E (eV)` |
| Data | `n` and `k`, or `eps1` and `eps2`, `e1` and `e2`, `epsilon1` and `epsilon2` |

Without a unit in the header, nm or eV is assumed. The function stops with an error if there is no wavelength or energy column, if the wavelengths come out below 50 nm (µm without the unit), or if two columns mean the same thing. With n but no k it gives a warning and sets k = 0. Rows with missing values are left out, with a warning.

## Formulas

ε₁ + iε₂ = (n + ik)², so with |ε| = √(ε₁² + ε₂²):

$$n = \sqrt{\frac{|\varepsilon| + \varepsilon_1}{2}} \qquad k = \sqrt{\frac{|\varepsilon| - \varepsilon_1}{2}} \qquad R = \frac{(n-1)^2 + k^2}{(n+1)^2 + k^2}$$

k takes the sign of ε₂, so noise around zero stays visible. R is for one surface in air. The back surface of the sample is not included.

## Tests

- Values worked out by hand: ε = 2.25 gives n = 1.5 and R = 4%, ε = 3 + 4i gives n = 2, k = 1 and R = 20%.
- Fused silica against the Corning HPFS 7980 data sheet at 656.3, 587.6 and 486.1 nm. The index at 587.6 nm is 1.4585, and all three agree within 0.00002.
- (n + ik)² gives back ε₁ and ε₂ across the absorption band.
- Upper and lower case headers, wavelength in nm, µm and Å, photon energy in either order, extra columns, rows with missing values, and the error cases above.

The measurement data is not included.
