import math

fs = 10000.0   
fc = 1000.0    
N  = 15        

M   = (N - 1) // 2
fcn = fc / fs     

# 1. Ideal Low-Pass sinc
h = []
for n in range(N):
    m = n - M  # Offset from center: -7, -6, ..., 0, ..., +6, +7

    # Ideal LPF impulse response: sin(2*pi*fcn*m) / (pi*m)
    if m == 0:
        h_ideal = 2.0 * fcn
    else:
        h_ideal = math.sin(2.0 * math.pi * fcn * m) / (math.pi * m)

    # Hamming window: gently tapers the edges to reduce ripples
    w = 0.54 - 0.46 * math.cos(2.0 * math.pi * n / (N - 1))

    h.append(h_ideal * w)

# 3. Normalize so DC gain (sum of all taps) equals exactly 1.0
dc_gain = sum(h)
h_norm = [val / dc_gain for val in h]

# 4. Convert floating-point taps to 16-bit signed Q1.15 integers
taps_q15 = [round(val * 32768) for val in h_norm]

print(f"DC gain before normalizing: {dc_gain:.6f}")
print(f"Sum of Q1.15 taps:          {sum(taps_q15)} (32768 = 1.0000)\n")
print("Tap |   m  |  Float Tap  | Q1.15 Dec | Verilog Constant")
print("----+------+-------------+-----------+-----------------------")
for n in range(N):
    val = taps_q15[n]
    sign_str = f"-16'sd{abs(val)}" if val < 0 else f" 16'sd{val}"
    print(f" {n:2d} | {n-M:+3d}  | {h_norm[n]:+10.6f}  |  {val:+6d}   | localparam signed [15:0] TAP{n:<2d} = {sign_str};")