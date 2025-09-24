import numpy as np
import pandas as pd
from matplotlib import pyplot as plt
from scipy.optimize import leastsq

# Birch-Murnaghan equation of state
def Birch_Murnaghan(p, x):
    E0, V0, B0, B1 = p
    eta = (V0 / (x**3)) ** (1/3)  # More readable form
    return E0 + (9 * V0 * B0 / 16) * ((eta**2 - 1)**3 * B1 + 
                                      (eta**2 - 1)**2 * (6 - 4 * eta**2))

# Define error function
def error(p, x, y):
    return Birch_Murnaghan(p, x) - y

def main():
    # Read data from text file (space or tab delimited)
    filename = "energy.txt"
    # If your file has no header, use names parameter instead of header
    DataFrame = pd.read_csv(filename, sep='\s+', names=['lat', 'ene'])
    x = np.array(DataFrame['lat'])
    y = np.array(DataFrame['ene'])
    
    # Initial guess for parameters: [E0, V0, B0, B1]
    # E0 = minimum energy, V0 = equilibrium volume (lat^3), B0 = bulk modulus, B1 = pressure derivative
    p0 = [min(y), x[np.argmin(y)]**3, 100, 1]  # Better initial guess using position of minimum
    
    # Fit the curve using least squares
    para = leastsq(error, p0, args=(x, y))
    y_fitted = Birch_Murnaghan(para[0], x)
    
    # Print results
    print()
    # print("================================================")
    print(f"Emin                     = {para[0][0]:5.8f} eV")
    print(f"lattice parameter        = {para[0][1]**(1/3):5.8f}")
    print(f"Bulk modulus B0          = {para[0][2]:5.8f} GPa")
    print(f"Pressure derivative B1   = {para[0][3]:5.8f}")
    
    # Data visualization
    plt.figure(figsize=(8, 6))
    plt.scatter(x, y, 20, color='r', label='DFT computed data')
    plt.plot(x, y_fitted, '-b', label='Birch-Murnaghan fitting')
    plt.xlabel('Lattice scale factor', fontsize=20)
    plt.ylabel('Energy (eV)', fontsize=20)
    plt.legend(fontsize=12)
    plt.grid(True)
    plt.savefig('Birch-Murnaghan_fitting.png')
    # print("================================================")
    print()

if __name__ == "__main__":
    main()