%% Bit-Exact Fixed-Point CORDIC Vectoring (atan2) Reference Model
clear; clc; close all;

% --- Parameters (must match Verilog module parameters) ---
D = 4;                  % Signed integer bits (covers [-8, 8 - 2^-W])
W = 24;                 % Fractional bits
N = 24;                 % Number of CORDIC stages / iterations
GM = 2;                 % MSB guard bits
GL = ceil(log2(N));     % LSB guard bits ($clog2(N))

IN_WIDTH  = D + W;
Z_WIDTH   = W + GL + 3;
NUM_TESTS = 1000;

%% 1. Generate Quantized LUT & Write 'atan_table.mem' for Verilog $readmemh
% Entries 1..N correspond to Verilog indices 0..N-1: atan(2^-j)
% Entry N+1 corresponds to Verilog index N: pi
j_idx = (0:N-1).';
atan_lut = int64(round(atan(2 .^ (-j_idx)) * (2^(W + GL))));
pi_lut   = int64(round(pi * (2^(W + GL))));
atan_table = [atan_lut; pi_lut];  % Length N + 1

% Export hex file matching Z_WIDTH bits
hex_digits = ceil(Z_WIDTH / 4);
fid_mem = fopen('atan_table.mem', 'w');
for idx = 1:length(atan_table)
    val = mod(atan_table(idx), int64(2)^Z_WIDTH); % Two's-complement wrap
    fprintf(fid_mem, '%0*X\n', hex_digits, val);
end
fclose(fid_mem);

%% 2. Generate Random Fixed-Point Test Vectors Across Full [-8, 8) Range
rng(1069);
min_val = -2^(IN_WIDTH - 1);
max_val =  2^(IN_WIDTH - 1) - 1;

x_in_int = int64(randi([min_val, max_val], NUM_TESTS, 1));
y_in_int = int64(randi([min_val, max_val], NUM_TESTS, 1));

% Avoid (0, 0) singular point
zero_mask = (x_in_int == 0) & (y_in_int == 0);
x_in_int(zero_mask) = 1;

% Export input test vectors in hex for Verilog testbench ($readmemh)
in_hex_digits = ceil(IN_WIDTH / 4);
fid_vec = fopen('test_vectors_in.mem', 'w');
for k = 1:NUM_TESTS
    x_hex = mod(x_in_int(k), int64(2)^IN_WIDTH);
    y_hex = mod(y_in_int(k), int64(2)^IN_WIDTH);
    fprintf(fid_vec, '%0*X %0*X\n', in_hex_digits, x_hex, in_hex_digits, y_hex);
end
fclose(fid_vec);

%% 3. Run 1:1 Bit-Exact Fixed-Point CORDIC Pipeline
angle_out_int = zeros(NUM_TESTS, 1, 'int64');
half_lsb = bitshift(int64(1), GL - 1);

for k = 1:NUM_TESTS
    xin = x_in_int(k);
    yin = y_in_int(k);

    % --- Stage 0: Sign-extend by GM, pad LSBs by GL, fold Quadrants II/III ---
    x_ext = bitshift(xin, GL);
    y_ext = bitshift(yin, GL);

    if xin >= 0
        x = x_ext;
        y = y_ext;
        z = int64(0);
    else
        x = -x_ext;
        y = -y_ext;
        if yin >= 0
            z =  atan_table(N + 1);  % +PI
        else
            z = -atan_table(N + 1);  % -PI
        end
    end

    % --- Stages 0 .. N-1: Vectoring Iterations ---
    for j = 0:N-1
        shifted_x = bitshift(x, -j); % Arithmetic right shift (x >>> j)
        shifted_y = bitshift(y, -j); % Arithmetic right shift (y >>> j)

        if y >= 0
            x_next = x + shifted_y;
            y_next = y - shifted_x;
            z_next = z + atan_table(j + 1);
        else
            x_next = x - shifted_y;
            y_next = y + shifted_x;
            z_next = z - atan_table(j + 1);
        end

        x = x_next;
        y = y_next;
        z = z_next;
    end

    % --- Output Rounding & Guard-Bit Truncation ---
    if z < 0
        z_rounded = z - half_lsb;
    else
        z_rounded = z + half_lsb;
    end
    angle_out_int(k) = bitshift(z_rounded, -GL);
end

% Save expected fixed-point output integers & hex for Verilog comparison
out_width = W + 3;
out_hex_digits = ceil(out_width / 4);
fid_exp = fopen('expected_out.mem', 'w');
for k = 1:NUM_TESTS
    out_hex = mod(angle_out_int(k), int64(2)^out_width);
    fprintf(fid_exp, '%0*X\n', out_hex_digits, out_hex);
end
fclose(fid_exp);

%% 4. Compare Fixed-Point CORDIC vs. Built-In MATLAB atan2
x_real     = double(x_in_int) / (2^W);
y_real     = double(y_in_int) / (2^W);
cordic_rad = double(angle_out_int) / (2^W);
ref_rad    = atan2(y_real, x_real);

abs_err = abs(cordic_rad - ref_rad);
fprintf('Max Absolute Error : %.6e rad (%.2f LSBs)\n', max(abs_err), max(abs_err) * 2^W);
fprintf('RMS Error          : %.6e rad\n', rms(cordic_rad - ref_rad));

figure('Name', 'CORDIC vs MATLAB atan2');
subplot(2,1,1);
plot(ref_rad, 'b.', 'MarkerSize', 6); hold on;
plot(cordic_rad, 'ro', 'MarkerSize', 4);
grid on; legend('MATLAB atan2', 'Fixed-Point CORDIC');
ylabel('Angle (rad)'); title(sprintf('CORDIC Vectoring Accuracy (W = %d, N = %d)', W, N));

subplot(2,1,2);
plot(abs_err * (2^W), 'k.-');
grid on; ylabel('Error (LSBs)'); xlabel('Test Vector Index');
title('Absolute Quantization + Iteration Error in Output LSBs');