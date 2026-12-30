import math

fs = 10000.0   # Sample rate: 10 kHz
fc = 1000.0    # Cutoff frequency: 1 kHz

# 1. Bilinear transform for a 2nd-order Butterworth LPF
K = math.tan(math.pi * fc / fs)
norm = 1.0 + math.sqrt(2.0) * K + K * K

b0 = (K * K) / norm
b1 = 2.0 * b0
b2 = b0
a1 = 2.0 * (K * K - 1.0) / norm
a2 = (1.0 - math.sqrt(2.0) * K + K * K) / norm

# 2. Quantize coefficients to 16-bit signed Q2.14 (scale by 2^14 = 16384)
SCALE = 16384
B0 = round(b0 * SCALE)
B1 = round(b1 * SCALE)
B2 = round(b2 * SCALE)
A1 = round(a1 * SCALE)
A2 = round(a2 * SCALE)

def fmt(val):
    return f"-16'sd{abs(val)}" if val < 0 else f" 16'sd{val}"

print(f"Float coeffs: b0={b0:.6f}, b1={b1:.6f}, b2={b2:.6f}, a1={a1:.6f}, a2={a2:.6f}")
print(f"Q2.14 coeffs (DC gain = {(B0+B1+B2)/(SCALE+A1+A2):.6f}):\n")
print(f"localparam signed [15:0] B0 = {fmt(B0)};")
print(f"localparam signed [15:0] B1 = {fmt(B1)};")
print(f"localparam signed [15:0] B2 = {fmt(B2)};")
print(f"localparam signed [15:0] A1 = {fmt(A1)};")
print(f"localparam signed [15:0] A2 = {fmt(A2)};\n")

# 3. Exact integer impulse response (matches Verilog '>>> 14' bit-for-bit)
x = [32767] + [0] * 7
x1 = x2 = y1 = y2 = 0
print("Expected integer impulse response (matches Verilog):")
for n, x0 in enumerate(x):
    sum_all = B0 * x0 + B1 * x1 + B2 * x2 - A1 * y1 - A2 * y2
    y0 = sum_all >> 14   # Python >> on signed ints = arithmetic floor shift
    y0 = max(-32768, min(32767, y0))
    print(f"  n={n}: y_out = {y0:6d}")
    x2, x1 = x1, x0
    y2, y1 = y1, y0